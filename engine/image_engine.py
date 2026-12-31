from __future__ import annotations

import gc
import math
import os
import random
import tempfile
import threading
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Callable, Optional

import mlx.core as mx
import psutil
from huggingface_hub import scan_cache_dir
from PIL import Image, ImageOps


@dataclass(frozen=True)
class ImageModelSpec:
    id: str
    name: str
    subtitle: str
    repo_id: str
    cache_repos: tuple[str, ...]
    backend: str
    quantize: int
    default_steps: int
    default_guidance: float
    est_ram_gb: float
    est_disk_gb: float
    recommended: bool = False


IMAGE_MODELS: dict[str, ImageModelSpec] = {
    "flux2-klein-4b": ImageModelSpec(
        id="flux2-klein-4b",
        name="FLUX.2 Klein 4B · MLX 4-bit",
        subtitle="Open-access 4-step next-gen diffusion built for Apple Silicon",
        repo_id="black-forest-labs/FLUX.2-klein-4B",
        cache_repos=("mflux-community/flux2-klein-4b-mflux-q4", "black-forest-labs/FLUX.2-klein-4B"),
        backend="flux2-klein-4b",
        quantize=4,
        default_steps=4,
        default_guidance=1.0,
        est_ram_gb=6.4,
        est_disk_gb=4.3,
        recommended=True,
    ),
    "z-image-turbo-4bit": ImageModelSpec(
        id="z-image-turbo-4bit",
        name="Z-Image Turbo · MLX 4-bit",
        subtitle="Photorealism & crisp typography in 6–9 steps (open-access)",
        repo_id="Tongyi-MAI/Z-Image-Turbo",
        cache_repos=("mflux-community/z-image-turbo-mflux-q4", "Tongyi-MAI/Z-Image-Turbo"),
        backend="z-image-turbo",
        quantize=4,
        default_steps=6,
        default_guidance=0.0,
        est_ram_gb=6.8,
        est_disk_gb=6.0,
        recommended=False,
    ),
    "flux-schnell-4bit": ImageModelSpec(
        id="flux-schnell-4bit",
        name="FLUX.1 Schnell · MLX 4-bit",
        subtitle="Classic 4-step studio synthesis (requires HF login if gated)",
        repo_id="black-forest-labs/FLUX.1-schnell",
        cache_repos=("mflux-community/flux1-schnell-mflux-q4", "black-forest-labs/FLUX.1-schnell"),
        backend="flux1-schnell",
        quantize=4,
        default_steps=4,
        default_guidance=0.0,
        est_ram_gb=7.2,
        est_disk_gb=6.8,
        recommended=False,
    ),
}


def inspect_cached_repos() -> dict[str, float]:
    """Return mapping of HF repo_id -> size on disk in GB."""
    result: dict[str, float] = {}
    try:
        cache_info = scan_cache_dir()
        for repo in cache_info.repos:
            result[repo.repo_id] = round(repo.size_on_disk / (1024 ** 3), 2)
    except Exception:
        pass
    return result


class _StepCallback:
    def __init__(
        self,
        total_steps: int,
        on_progress: Callable[[int, int, str], None],
        cancel_event: Optional[threading.Event] = None,
    ):
        self.total_steps = max(1, total_steps)
        self.on_progress = on_progress
        self.cancel_event = cancel_event
        self.step_count = 0

    def call_in_loop(self, t, seed, prompt, latents, config, time_steps, **kwargs):
        if self.cancel_event is not None and self.cancel_event.is_set():
            raise RuntimeError("Image generation cancelled.")
        self.step_count += 1
        step = min(self.step_count, self.total_steps)
        self.on_progress(step, self.total_steps, f"Denoising step {step} / {self.total_steps}")


def _load_clean_rgb(path: str) -> Image.Image:
    """Open an image, normalize EXIF orientation, and convert cleanly to RGB."""
    img = Image.open(path)
    img = ImageOps.exif_transpose(img)
    if img.mode in ("RGBA", "LA") or (img.mode == "P" and "transparency" in img.info):
        bg = Image.new("RGB", img.size, (245, 242, 237))
        rgba = img.convert("RGBA")
        bg.paste(rgba, mask=rgba.split()[-1])
        return bg
    return img.convert("RGB")


def _compose_moodboard_sheet(
    paths: list[str],
    out_path: Path,
    target_size: tuple[int, int] = (1024, 1024),
) -> str:
    """Pack an arbitrary list of inspiration images into a clean, aspect-preserved moodboard tile."""
    n = len(paths)
    if n == 1:
        img = _load_clean_rgb(paths[0])
        img.save(out_path, format="PNG")
        return str(out_path)

    canvas_w, canvas_h = target_size
    cols = max(1, math.ceil(math.sqrt(n * (canvas_w / max(1, canvas_h)))))
    rows = max(1, math.ceil(n / cols))
    gap = 12 if n <= 9 else 6
    cell_w = max(32, (canvas_w - gap * (cols + 1)) // cols)
    cell_h = max(32, (canvas_h - gap * (rows + 1)) // rows)

    canvas = Image.new("RGB", (canvas_w, canvas_h), (245, 242, 237))

    for idx, p in enumerate(paths):
        r = idx // cols
        c = idx % cols
        # Center the last row nicely if partially filled
        items_in_row = cols if r < rows - 1 else (n - r * cols)
        row_total_w = items_in_row * cell_w + (items_in_row + 1) * gap
        row_offset_x = (canvas_w - row_total_w) // 2

        try:
            tile = _load_clean_rgb(p)
        except Exception:
            continue

        fitted = ImageOps.contain(tile, (cell_w, cell_h), method=Image.Resampling.LANCZOS)
        x = row_offset_x + gap + c * (cell_w + gap) + (cell_w - fitted.width) // 2
        y = gap + r * (cell_h + gap) + (cell_h - fitted.height) // 2
        canvas.paste(fitted, (x, y))

    canvas.save(out_path, format="PNG")
    return str(out_path)


def _prepare_reference_inputs(
    valid_paths: list[str],
    max_refs: int,
    tmp_dir: Path,
    target_size: tuple[int, int] = (1024, 1024),
) -> list[str]:
    """
    Prepare an unlimited list of inspiration images for multi-reference conditioning.
    - Up to `max_refs` images: normalize EXIF/RGB and pass individually for full-res attention.
    - More than `max_refs` images: partition evenly into `max_refs` crisp moodboard sheets
      so EVERY image is visually conditioned without exceeding unified memory.
    """
    if not valid_paths:
        return []

    if len(valid_paths) <= max_refs:
        normalized: list[str] = []
        for idx, p in enumerate(valid_paths):
            out_file = tmp_dir / f"ref_{idx}.png"
            try:
                img = _load_clean_rgb(p)
                img.save(out_file, format="PNG")
                normalized.append(str(out_file))
            except Exception:
                normalized.append(p)
        return normalized

    buckets: list[list[str]] = [[] for _ in range(max_refs)]
    for idx, p in enumerate(valid_paths):
        buckets[idx % max_refs].append(p)

    sheets: list[str] = []
    for b_idx, bucket in enumerate(buckets):
        if not bucket:
            continue
        sheet_path = tmp_dir / f"moodboard_{b_idx}.png"
        sheets.append(_compose_moodboard_sheet(bucket, sheet_path, target_size=target_size))
    return sheets


class ImageEngine:
    def __init__(self) -> None:
        self._loaded_id: Optional[str] = None
        self._loaded_edit_mode: bool = False
        self._model = None
        self._cancel_event = threading.Event()
        self._configure_mlx_memory_limit()

    def _configure_mlx_memory_limit(self) -> None:
        """Keep MLX Metal cache bounded so back-to-back renders never exhaust unified memory."""
        try:
            total_gb = psutil.virtual_memory().total / (1024 ** 3)
            cache_bytes = int((1.0 if total_gb <= 26 else 2.0) * (1024 ** 3))
            if hasattr(mx, "set_cache_limit"):
                mx.set_cache_limit(cache_bytes)
            elif hasattr(mx, "metal") and hasattr(mx.metal, "set_cache_limit"):
                mx.metal.set_cache_limit(cache_bytes)
        except Exception:
            pass

    def _flush_mlx_memory(self) -> None:
        gc.collect()
        try:
            if hasattr(mx, "synchronize"):
                mx.synchronize()
        except Exception:
            pass
        try:
            mx.clear_cache()
        except Exception:
            try:
                mx.metal.clear_cache()
            except Exception:
                pass

    def request_cancel(self) -> None:
        self._cancel_event.set()

    @property
    def loaded_model_id(self) -> Optional[str]:
        return self._loaded_id

    def unload(self) -> None:
        if self._model is not None:
            del self._model
            self._model = None
        self._loaded_id = None
        self._loaded_edit_mode = False
        self._flush_mlx_memory()

    def _load(self, model_id: str, on_status: Callable[[str], None], use_edit: bool = False) -> None:
        if self._loaded_id == model_id and self._loaded_edit_mode == use_edit and self._model is not None:
            return

        spec = IMAGE_MODELS.get(model_id)
        if spec is None:
            raise ValueError(f"Unknown image model: {model_id}")

        self.unload()
        mode_note = " (Multi-Image Inspo)" if use_edit else ""
        on_status(f"Preparing Apple Silicon image studio{mode_note}…")

        from mflux.models.common.config.model_config import ModelConfig

        if spec.backend == "flux2-klein-4b":
            if use_edit:
                from mflux.models.flux2.variants.edit.flux2_klein_edit import Flux2KleinEdit

                self._model = Flux2KleinEdit(
                    model_config=ModelConfig.flux2_klein_4b(),
                    quantize=spec.quantize,
                )
            else:
                from mflux.models.flux2.variants.txt2img.flux2_klein import Flux2Klein

                self._model = Flux2Klein(
                    model_config=ModelConfig.flux2_klein_4b(),
                    quantize=spec.quantize,
                )
        elif spec.backend == "flux1-schnell":
            from mflux.models.flux.variants.txt2img.flux import Flux1

            self._model = Flux1(
                model_config=ModelConfig.schnell(),
                quantize=spec.quantize,
            )
        elif spec.backend == "z-image-turbo":
            from mflux.models.z_image.variants.z_image import ZImage

            self._model = ZImage(
                model_config=ModelConfig.z_image_turbo(),
                quantize=spec.quantize,
            )
        else:
            raise ValueError(f"Unsupported backend: {spec.backend}")

        self._loaded_id = model_id
        self._loaded_edit_mode = use_edit

    def generate(
        self,
        *,
        model_id: str,
        prompt: str,
        width: int,
        height: int,
        steps: int,
        guidance: float,
        seed: Optional[int],
        output_path: Path,
        image_path: Optional[str] = None,
        image_paths: Optional[list[str]] = None,
        image_strength: Optional[float] = None,
        reference_mode: str = "inspo",
        on_event: Callable[[dict], None],
    ) -> dict:
        t0 = time.perf_counter()
        self._cancel_event.clear()
        actual_seed = seed if (seed is not None and seed >= 0) else random.randint(0, 2**31 - 1)
        w = max(256, (width // 16) * 16)
        h = max(256, (height // 16) * 16)

        # Keep Apple Silicon unified memory clean between back-to-back renders
        vm = psutil.virtual_memory()
        if vm.percent >= 78.0:
            on_event(
                {
                    "phase": "memory",
                    "progress": 0.04,
                    "message": f"Clearing Apple Silicon GPU cache ({int(vm.percent)}% memory used)…",
                }
            )
            self._flush_mlx_memory()

        # Merge image_paths + legacy single image_path, deduplicated in order
        raw_refs: list[str] = []
        if image_paths:
            raw_refs.extend(image_paths)
        if image_path:
            raw_refs.append(image_path)

        valid_refs: list[str] = []
        seen: set[str] = set()
        for p in raw_refs:
            if p and p not in seen and os.path.exists(p):
                seen.add(p)
                valid_refs.append(p)

        spec = IMAGE_MODELS.get(model_id)
        if spec is None:
            raise ValueError(f"Unknown image model: {model_id}")

        use_flux2_inspo = (
            spec.backend == "flux2-klein-4b"
            and len(valid_refs) > 0
            and reference_mode != "img2img"
        )

        on_event({"phase": "loading", "progress": 0.05, "message": "Preparing Apple Silicon MLX pipeline…"})
        self._load(
            model_id,
            lambda msg: on_event({"phase": "loading", "progress": 0.12, "message": msg}),
            use_edit=use_flux2_inspo,
        )

        step_cb = _StepCallback(
            total_steps=steps,
            on_progress=lambda s, tot, msg: on_event(
                {
                    "phase": "denoising",
                    "step": s,
                    "total_steps": tot,
                    "progress": 0.15 + 0.78 * (s / max(1, tot)),
                    "message": msg,
                }
            ),
            cancel_event=self._cancel_event,
        )

        prev_callbacks = None
        if hasattr(self._model, "callbacks") and hasattr(self._model.callbacks, "register"):
            try:
                if hasattr(self._model.callbacks, "in_loop"):
                    prev_callbacks = list(self._model.callbacks.in_loop)
                self._model.callbacks.register(step_cb)
            except Exception:
                pass

        generated = None
        try:
            with tempfile.TemporaryDirectory(prefix="sable_inspo_") as tmp_dir_str:
                tmp_dir = Path(tmp_dir_str)

                if use_flux2_inspo:
                    ref_inputs = _prepare_reference_inputs(
                        valid_refs,
                        max_refs=4,
                        tmp_dir=tmp_dir,
                        target_size=(1024, 1024),
                    )
                    sheet_note = (
                        f" via {len(ref_inputs)} moodboard sheets"
                        if len(valid_refs) > len(ref_inputs)
                        else ""
                    )
                    on_event(
                        {
                            "phase": "denoising",
                            "step": 0,
                            "total_steps": steps,
                            "progress": 0.16,
                            "message": f"Conditioning on {len(valid_refs)} inspo image(s){sheet_note} ({w}×{h}, {steps} steps)…",
                        }
                    )
                    generated = self._model.generate_image(
                        seed=actual_seed,
                        prompt=prompt,
                        num_inference_steps=steps,
                        height=h,
                        width=w,
                        guidance=1.0,
                        image_paths=ref_inputs,
                    )
                else:
                    ref_note = f" · {len(valid_refs)} ref" if valid_refs else ""
                    on_event(
                        {
                            "phase": "denoising",
                            "step": 0,
                            "total_steps": steps,
                            "progress": 0.16,
                            "message": f"Synthesizing {w}×{h} ({steps} steps{ref_note})…",
                        }
                    )
                    kwargs = {
                        "seed": actual_seed,
                        "prompt": prompt,
                        "num_inference_steps": steps,
                        "height": h,
                        "width": w,
                    }
                    if spec.backend == "flux2-klein-4b":
                        kwargs["guidance"] = guidance if guidance > 0 else 1.0
                    elif spec.backend.startswith("flux1"):
                        kwargs["guidance"] = guidance
                    elif guidance > 0:
                        kwargs["guidance"] = guidance

                    if valid_refs:
                        ref_inputs = _prepare_reference_inputs(
                            valid_refs,
                            max_refs=1,
                            tmp_dir=tmp_dir,
                            target_size=(w, h),
                        )
                        kwargs["image_path"] = ref_inputs[0]
                        kwargs["image_strength"] = image_strength if image_strength is not None else 0.55

                    generated = self._model.generate_image(**kwargs)

            on_event({"phase": "saving", "progress": 0.96, "message": "Writing studio PNG…"})
            output_path.parent.mkdir(parents=True, exist_ok=True)
            generated.save(path=str(output_path), overwrite=True)
        finally:
            if prev_callbacks is not None and self._model is not None and hasattr(self._model, "callbacks") and hasattr(self._model.callbacks, "in_loop"):
                try:
                    self._model.callbacks.in_loop = prev_callbacks
                except Exception:
                    pass
            generated = None
            self._flush_mlx_memory()

        elapsed = round(time.perf_counter() - t0, 2)

        return {
            "path": str(output_path),
            "width": w,
            "height": h,
            "seed": actual_seed,
            "steps": steps,
            "model_id": model_id,
            "duration_sec": elapsed,
            "reference_count": len(valid_refs),
        }
