from __future__ import annotations

import gc
import os
import random
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Callable, Optional

import mlx.core as mx
from huggingface_hub import scan_cache_dir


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
    def __init__(self, total_steps: int, on_progress: Callable[[int, int, str], None]):
        self.total_steps = max(1, total_steps)
        self.on_progress = on_progress
        self.step_count = 0

    def call_in_loop(self, t, seed, prompt, latents, config, time_steps, **kwargs):
        self.step_count += 1
        step = min(self.step_count, self.total_steps)
        self.on_progress(step, self.total_steps, f"Denoising step {step} / {self.total_steps}")


class ImageEngine:
    def __init__(self) -> None:
        self._loaded_id: Optional[str] = None
        self._model = None

    @property
    def loaded_model_id(self) -> Optional[str]:
        return self._loaded_id

    def unload(self) -> None:
        if self._model is not None:
            del self._model
            self._model = None
        self._loaded_id = None
        gc.collect()
        try:
            mx.clear_cache()
        except Exception:
            try:
                mx.metal.clear_cache()
            except Exception:
                pass

    def _load(self, model_id: str, on_status: Callable[[str], None]) -> None:
        if self._loaded_id == model_id and self._model is not None:
            return

        spec = IMAGE_MODELS.get(model_id)
        if spec is None:
            raise ValueError(f"Unknown image model: {model_id}")

        self.unload()
        on_status(f"Loading {spec.name} into Apple Silicon Unified Memory…")

        from mflux.models.common.config.model_config import ModelConfig

        if spec.backend == "flux2-klein-4b":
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
        image_strength: Optional[float] = None,
        on_event: Callable[[dict], None],
    ) -> dict:
        t0 = time.perf_counter()
        actual_seed = seed if (seed is not None and seed >= 0) else random.randint(0, 2**31 - 1)
        w = max(256, (width // 16) * 16)
        h = max(256, (height // 16) * 16)

        on_event({"phase": "loading", "progress": 0.05, "message": "Preparing Apple Silicon MLX pipeline…"})
        self._load(model_id, lambda msg: on_event({"phase": "loading", "progress": 0.12, "message": msg}))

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
        )

        prev_callbacks = None
        if hasattr(self._model, "callbacks") and hasattr(self._model.callbacks, "register"):
            try:
                if hasattr(self._model.callbacks, "in_loop"):
                    prev_callbacks = list(self._model.callbacks.in_loop)
                self._model.callbacks.register(step_cb)
            except Exception:
                pass

        on_event(
            {
                "phase": "denoising",
                "step": 0,
                "total_steps": steps,
                "progress": 0.16,
                "message": f"Synthesizing {w}×{h} ({steps} steps)…",
            }
        )

        kwargs = {
            "seed": actual_seed,
            "prompt": prompt,
            "num_inference_steps": steps,
            "height": h,
            "width": w,
        }
        spec = IMAGE_MODELS[model_id]
        if spec.backend == "flux2-klein-4b":
            kwargs["guidance"] = guidance if guidance > 0 else 1.0
        elif spec.backend.startswith("flux1"):
            kwargs["guidance"] = guidance
        elif guidance > 0:
            kwargs["guidance"] = guidance

        if image_path and os.path.exists(image_path):
            kwargs["image_path"] = image_path
            kwargs["image_strength"] = image_strength if image_strength is not None else 0.55

        generated = self._model.generate_image(**kwargs)

        if prev_callbacks is not None and hasattr(self._model, "callbacks") and hasattr(self._model.callbacks, "in_loop"):
            try:
                self._model.callbacks.in_loop = prev_callbacks
            except Exception:
                pass

        on_event({"phase": "saving", "progress": 0.96, "message": "Writing studio PNG…"})
        output_path.parent.mkdir(parents=True, exist_ok=True)
        generated.save(path=str(output_path), overwrite=True)

        elapsed = round(time.perf_counter() - t0, 2)
        try:
            mx.clear_cache()
        except Exception:
            pass

        return {
            "path": str(output_path),
            "width": w,
            "height": h,
            "seed": actual_seed,
            "steps": steps,
            "model_id": model_id,
            "duration_sec": elapsed,
        }
