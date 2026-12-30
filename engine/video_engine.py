from __future__ import annotations

import gc
import math
import os
import random
import subprocess
import threading
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Callable, Optional

import cv2
import imageio.v2 as imageio
import imageio_ffmpeg
import numpy as np
import torch
from PIL import Image


@dataclass(frozen=True)
class VideoModelSpec:
    id: str
    name: str
    subtitle: str
    repo_id: str
    backend: str
    supports_i2v: bool
    supports_outpaint: bool
    default_width: int
    default_height: int
    default_frames: int
    default_steps: int
    fps: int
    est_ram_gb: float
    est_disk_gb: float
    recommended: bool = False


VIDEO_MODELS: dict[str, VideoModelSpec] = {
    "wan2.1-vace-1.3b": VideoModelSpec(
        id="wan2.1-vace-1.3b",
        name="Wan 2.1 VACE · 1.3B (Outpaint & VFX)",
        subtitle="Full-length streaming AI video outpainting tuned for 24 GB M4",
        repo_id="Wan-AI/Wan2.1-VACE-1.3B-diffusers",
        backend="wan_vace",
        supports_i2v=False,
        supports_outpaint=True,
        default_width=640,
        default_height=384,
        default_frames=25,
        default_steps=16,
        fps=16,
        est_ram_gb=13.2,
        est_disk_gb=9.2,
        recommended=True,
    ),
    "wan2.1-t2v-1.3b": VideoModelSpec(
        id="wan2.1-t2v-1.3b",
        name="Wan 2.1 · 1.3B (Text-to-Video MPS)",
        subtitle="Fluid 480p motion tuned for 24 GB M4 Unified Memory",
        repo_id="Wan-AI/Wan2.1-T2V-1.3B-Diffusers",
        backend="wan",
        supports_i2v=False,
        supports_outpaint=False,
        default_width=480,
        default_height=320,
        default_frames=17,
        default_steps=20,
        fps=16,
        est_ram_gb=12.5,
        est_disk_gb=7.8,
        recommended=True,
    ),
    "ltx-video-2b": VideoModelSpec(
        id="ltx-video-2b",
        name="LTX-Video · 2B DiT (T2V & I2V)",
        subtitle="Fast cinematic text-to-video and image-to-video synthesis",
        repo_id="Lightricks/LTX-Video",
        backend="ltx",
        supports_i2v=True,
        supports_outpaint=False,
        default_width=512,
        default_height=320,
        default_frames=25,
        default_steps=20,
        fps=24,
        est_ram_gb=13.5,
        est_disk_gb=9.4,
        recommended=False,
    ),
}


def probe_video(video_path: str, preview_path: Path) -> dict:
    """Inspect a local video file and extract a representative preview frame."""
    cap = cv2.VideoCapture(video_path)
    if not cap.isOpened():
        raise ValueError(f"Could not open video file: {video_path}")
    try:
        width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
        height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
        fps = float(cap.get(cv2.CAP_PROP_FPS) or 24.0)
        frame_count = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
        duration = round(frame_count / fps, 2) if fps > 0 else 0.0

        target_idx = min(max(0, frame_count // 10), max(0, frame_count - 1))
        cap.set(cv2.CAP_PROP_POS_FRAMES, target_idx)
        ok, frame = cap.read()
        if not ok:
            cap.set(cv2.CAP_PROP_POS_FRAMES, 0)
            ok, frame = cap.read()
        if ok and frame is not None:
            rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
            preview_path.parent.mkdir(parents=True, exist_ok=True)
            Image.fromarray(rgb).save(preview_path, format="PNG")
        else:
            raise ValueError("Video contains no readable frames.")

        return {
            "path": video_path,
            "width": width,
            "height": height,
            "fps": round(fps, 2),
            "frame_count": frame_count,
            "duration_sec": duration,
            "preview_path": str(preview_path),
        }
    finally:
        cap.release()


def _is_scene_cut(img_a: np.ndarray, img_b: np.ndarray, threshold: float = 0.72) -> bool:
    """Fast HSV histogram correlation check to detect hard scene cuts across chunk boundaries."""
    try:
        a = cv2.cvtColor(cv2.resize(img_a.astype(np.uint8), (96, 54)), cv2.COLOR_RGB2HSV)
        b = cv2.cvtColor(cv2.resize(img_b.astype(np.uint8), (96, 54)), cv2.COLOR_RGB2HSV)
        hist_a = cv2.calcHist([a], [0, 1], None, [16, 16], [0, 180, 0, 256])
        hist_b = cv2.calcHist([b], [0, 1], None, [16, 16], [0, 180, 0, 256])
        cv2.normalize(hist_a, hist_a)
        cv2.normalize(hist_b, hist_b)
        corr = cv2.compareHist(hist_a, hist_b, cv2.HISTCMP_CORREL)
        return corr < threshold
    except Exception:
        return False


def _format_timecode(seconds: float) -> str:
    s = max(0, int(round(seconds)))
    m, sec = divmod(s, 60)
    h, m = divmod(m, 60)
    if h > 0:
        return f"{h:02d}:{m:02d}:{sec:02d}"
    return f"{m:02d}:{sec:02d}"


def _format_eta(seconds: float) -> str:
    s = max(0, int(round(seconds)))
    if s < 60:
        return f"{s}s"
    m, sec = divmod(s, 60)
    if m < 60:
        return f"{m}m {sec:02d}s"
    h, m = divmod(m, 60)
    return f"{h}h {m:02d}m"


def _mux_audio_if_present(rendered_mp4: Path, source_video: str) -> None:
    """Mux original audio stream into the outpainted MP4 using bundled ffmpeg binary."""
    ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
    tmp_out = rendered_mp4.with_suffix(".muxed.mp4")
    cmd = [
        ffmpeg,
        "-y",
        "-i", str(rendered_mp4),
        "-i", source_video,
        "-map", "0:v:0",
        "-map", "1:a:0?",
        "-c:v", "copy",
        "-c:a", "aac",
        "-b:a", "192k",
        "-shortest",
        str(tmp_out),
    ]
    try:
        res = subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=180)
        if res.returncode == 0 and tmp_out.exists() and tmp_out.stat().st_size > 1024:
            tmp_out.replace(rendered_mp4)
        elif tmp_out.exists():
            tmp_out.unlink(missing_ok=True)
    except Exception:
        if tmp_out.exists():
            tmp_out.unlink(missing_ok=True)


def _export_mp4(frames: list[Image.Image], mp4_path: Path, thumb_path: Path, fps: float) -> None:
    mp4_path.parent.mkdir(parents=True, exist_ok=True)
    if frames:
        frames[0].save(thumb_path, format="PNG")

    writer = imageio.get_writer(
        str(mp4_path),
        fps=max(6.0, min(30.0, float(fps))),
        codec="libx264",
        quality=9,
        pixelformat="yuv420p",
        macro_block_size=None,
    )
    try:
        for frame in frames:
            if isinstance(frame, Image.Image):
                arr = np.array(frame.convert("RGB"))
            else:
                arr = np.asarray(frame)
                if arr.dtype != np.uint8:
                    arr = np.clip(arr * 255.0, 0, 255).astype(np.uint8)
            writer.append_data(arr)
    finally:
        writer.close()


def _compute_outpaint_geometry(
    src_w: int,
    src_h: int,
    expand_left: float,
    expand_right: float,
    expand_top: float,
    expand_bottom: float,
    max_long_edge: int,
) -> tuple[int, int, int, int, int, int]:
    """
    Compute exact target canvas (W, H) and placed source rect (ox, oy, placed_w, placed_h)
    ensuring W and H are multiples of 16, non-expanded axes snap flush, and size fits Apple M4 24GB.
    """
    el = max(0.0, min(1.5, expand_left))
    er = max(0.0, min(1.5, expand_right))
    et = max(0.0, min(1.5, expand_top))
    eb = max(0.0, min(1.5, expand_bottom))

    raw_total_w = src_w * (1.0 + el + er)
    raw_total_h = src_h * (1.0 + et + eb)
    scale = max_long_edge / max(raw_total_w, raw_total_h)

    target_w = max(256, int(round((raw_total_w * scale) / 16.0)) * 16)
    target_h = max(256, int(round((raw_total_h * scale) / 16.0)) * 16)

    placed_w = max(64, int(round(src_w * scale)))
    placed_h = max(64, int(round(src_h * scale)))
    if el <= 0.005 and er <= 0.005:
        placed_w = target_w
    else:
        placed_w = min(placed_w, target_w)
    if et <= 0.005 and eb <= 0.005:
        placed_h = target_h
    else:
        placed_h = min(placed_h, target_h)

    ox = 0 if el <= 0.005 else int(round(src_w * el * scale))
    oy = 0 if et <= 0.005 else int(round(src_h * et * scale))
    ox = max(0, min(ox, target_w - placed_w))
    oy = max(0, min(oy, target_h - placed_h))

    return target_w, target_h, ox, oy, placed_w, placed_h


def _build_feathered_composite_alpha(
    target_w: int,
    target_h: int,
    ox: int,
    oy: int,
    placed_w: int,
    placed_h: int,
    feather_px: int,
    expand_left: float,
    expand_right: float,
    expand_top: float,
    expand_bottom: float,
) -> np.ndarray:
    mask = np.zeros((target_h, target_w), dtype=np.float32)
    f = max(0, min(feather_px, min(placed_w, placed_h) // 4))

    in_l = f // 2 if expand_left > 0.005 else 0
    in_r = f // 2 if expand_right > 0.005 else 0
    in_t = f // 2 if expand_top > 0.005 else 0
    in_b = f // 2 if expand_bottom > 0.005 else 0

    x0 = ox + in_l
    x1 = ox + placed_w - in_r
    y0 = oy + in_t
    y1 = oy + placed_h - in_b
    mask[y0:y1, x0:x1] = 1.0

    if f >= 2:
        k = f * 2 + 1
        blurred = cv2.GaussianBlur(mask, (k, k), sigmaX=f * 0.45, sigmaY=f * 0.45)
        if expand_top <= 0.005:
            blurred[oy : oy + f, x0:x1] = 1.0
        if expand_bottom <= 0.005:
            blurred[oy + placed_h - f : oy + placed_h, x0:x1] = 1.0
        if expand_left <= 0.005:
            blurred[y0:y1, ox : ox + f] = 1.0
        if expand_right <= 0.005:
            blurred[y0:y1, ox + placed_w - f : ox + placed_w] = 1.0
        hard_bounds = np.zeros((target_h, target_w), dtype=np.float32)
        hard_bounds[oy : oy + placed_h, ox : ox + placed_w] = 1.0
        mask = np.clip(blurred * hard_bounds, 0.0, 1.0)

    return mask[:, :, None]


class _StreamingFrameSampler:
    """Memory-constant sequential reader sampling frames at target_fps across arbitrarily long videos."""

    def __init__(self, video_path: str, target_fps: float, max_seconds: Optional[float]):
        self.cap = cv2.VideoCapture(video_path)
        if not self.cap.isOpened():
            raise ValueError(f"Cannot open video: {video_path}")

        self.src_w = int(self.cap.get(cv2.CAP_PROP_FRAME_WIDTH))
        self.src_h = int(self.cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
        self.src_fps = float(self.cap.get(cv2.CAP_PROP_FPS) or 24.0)
        self.src_frame_count = int(self.cap.get(cv2.CAP_PROP_FRAME_COUNT))
        self.src_duration = self.src_frame_count / self.src_fps if self.src_fps > 0 else 0.0

        self.out_fps = min(self.src_fps, max(6.0, float(target_fps)))
        self.effective_duration = min(self.src_duration, max_seconds) if (max_seconds and max_seconds > 0) else self.src_duration
        self.total_out_frames = max(5, int(round(self.effective_duration * self.out_fps)))
        self.stride = self.src_fps / self.out_fps

        self._cur_src_idx = -1
        self._last_rgb: Optional[np.ndarray] = None

    def read_range(self, start_out_idx: int, count: int) -> list[np.ndarray]:
        """Read `count` resampled RGB uint8 frames starting at sampled output index `start_out_idx`."""
        frames: list[np.ndarray] = []
        for out_i in range(start_out_idx, min(start_out_idx + count, self.total_out_frames)):
            desired_src = int(round(out_i * self.stride))
            if self.src_frame_count > 0:
                desired_src = min(desired_src, self.src_frame_count - 1)

            if desired_src < self._cur_src_idx or desired_src - self._cur_src_idx > 30:
                self.cap.set(cv2.CAP_PROP_POS_FRAMES, desired_src)
                self._cur_src_idx = desired_src - 1

            rgb = self._last_rgb
            while self._cur_src_idx < desired_src:
                ok, bgr = self.cap.read()
                if not ok or bgr is None:
                    break
                self._cur_src_idx += 1
                if self._cur_src_idx == desired_src:
                    rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
                    self._last_rgb = rgb

            if rgb is None:
                break
            frames.append(rgb)
        return frames

    def close(self) -> None:
        self.cap.release()


class VideoEngine:
    def __init__(self) -> None:
        self._loaded_key: Optional[str] = None
        self._pipe = None
        self._cancel_event = threading.Event()

    @property
    def loaded_model_id(self) -> Optional[str]:
        if not self._loaded_key:
            return None
        return self._loaded_key.split("::")[0]

    def request_cancel(self) -> None:
        self._cancel_event.set()

    def clear_cancel(self) -> None:
        self._cancel_event.clear()

    def unload(self) -> None:
        if self._pipe is not None:
            del self._pipe
            self._pipe = None
        self._loaded_key = None
        gc.collect()
        if torch.backends.mps.is_available():
            try:
                torch.mps.empty_cache()
            except Exception:
                pass

    def _device(self) -> str:
        return "mps" if torch.backends.mps.is_available() else "cpu"

    def _load(self, model_id: str, i2v: bool, on_status: Callable[[str], None]) -> None:
        key = f"{model_id}::{'i2v' if i2v else 't2v'}"
        if self._loaded_key == key and self._pipe is not None:
            return

        spec = VIDEO_MODELS.get(model_id)
        if spec is None:
            raise ValueError(f"Unknown video model: {model_id}")

        self.unload()
        device = self._device()
        dtype = torch.bfloat16 if device == "mps" else torch.float32
        on_status(f"Loading {spec.name} onto Apple Silicon {device.upper()}…")

        if spec.backend == "wan_vace":
            from diffusers import AutoencoderKLWan, UniPCMultistepScheduler, WanVACEPipeline

            vae = AutoencoderKLWan.from_pretrained(spec.repo_id, subfolder="vae", torch_dtype=torch.float32)
            pipe = WanVACEPipeline.from_pretrained(spec.repo_id, vae=vae, torch_dtype=dtype)
            pipe.scheduler = UniPCMultistepScheduler.from_config(pipe.scheduler.config, flow_shift=3.0)
            pipe.to(device)
            if hasattr(pipe, "vae") and hasattr(pipe.vae, "enable_tiling"):
                pipe.vae.enable_tiling()
            if hasattr(pipe, "vae") and hasattr(pipe.vae, "enable_slicing"):
                pipe.vae.enable_slicing()
            self._pipe = pipe

        elif spec.backend == "wan":
            from diffusers import AutoencoderKLWan, WanPipeline

            vae = AutoencoderKLWan.from_pretrained(spec.repo_id, subfolder="vae", torch_dtype=torch.float32)
            pipe = WanPipeline.from_pretrained(spec.repo_id, vae=vae, torch_dtype=dtype)
            pipe.to(device)
            if hasattr(pipe, "vae") and hasattr(pipe.vae, "enable_tiling"):
                pipe.vae.enable_tiling()
            if hasattr(pipe, "vae") and hasattr(pipe.vae, "enable_slicing"):
                pipe.vae.enable_slicing()
            self._pipe = pipe

        elif spec.backend == "ltx":
            if i2v:
                from diffusers import LTXImageToVideoPipeline

                pipe = LTXImageToVideoPipeline.from_pretrained(spec.repo_id, torch_dtype=dtype)
            else:
                from diffusers import LTXPipeline

                pipe = LTXPipeline.from_pretrained(spec.repo_id, torch_dtype=dtype)
            pipe.to(device)
            if hasattr(pipe, "vae") and hasattr(pipe.vae, "enable_tiling"):
                pipe.vae.enable_tiling()
            if hasattr(pipe, "vae") and hasattr(pipe.vae, "enable_slicing"):
                pipe.vae.enable_slicing()
            self._pipe = pipe
        else:
            raise ValueError(f"Unsupported video backend: {spec.backend}")

        self._loaded_key = key

    def generate(
        self,
        *,
        model_id: str,
        prompt: str,
        negative_prompt: str,
        width: int,
        height: int,
        num_frames: int,
        steps: int,
        guidance: float,
        seed: Optional[int],
        output_mp4: Path,
        thumb_png: Path,
        image_path: Optional[str] = None,
        on_event: Callable[[dict], None],
    ) -> dict:
        t0 = time.perf_counter()
        spec = VIDEO_MODELS.get(model_id)
        if spec is None:
            raise ValueError(f"Unknown video model: {model_id}")

        use_i2v = bool(image_path and os.path.exists(image_path) and spec.supports_i2v)
        actual_seed = seed if (seed is not None and seed >= 0) else random.randint(0, 2**31 - 1)

        if spec.backend == "ltx":
            w = max(256, (width // 32) * 32)
            h = max(256, (height // 32) * 32)
            k = max(1, round((num_frames - 1) / 8))
            nf = k * 8 + 1
        else:
            w = max(256, (width // 16) * 16)
            h = max(256, (height // 16) * 16)
            k = max(2, round((num_frames - 1) / 4))
            nf = k * 4 + 1

        on_event({"phase": "loading", "progress": 0.04, "message": "Preparing Apple Silicon video pipeline…"})
        self._load(model_id, use_i2v, lambda msg: on_event({"phase": "loading", "progress": 0.10, "message": msg}))

        def step_callback(_pipe, step_idx, _timestep, callback_kwargs):
            cur = step_idx + 1
            on_event(
                {
                    "phase": "denoising",
                    "step": cur,
                    "total_steps": steps,
                    "progress": 0.14 + 0.72 * (cur / max(1, steps)),
                    "message": f"Synthesizing temporal latents · step {cur} / {steps}",
                }
            )
            return callback_kwargs

        on_event(
            {
                "phase": "denoising",
                "step": 0,
                "total_steps": steps,
                "progress": 0.14,
                "message": f"Generating {nf} frames at {w}×{h}…",
            }
        )

        generator = torch.Generator(device="cpu").manual_seed(actual_seed)
        neg = negative_prompt.strip() or (
            "worst quality, blurry, jittery, distorted, static, watermark, text, artifacts"
        )

        call_kwargs = {
            "prompt": prompt,
            "negative_prompt": neg,
            "width": w,
            "height": h,
            "num_frames": nf,
            "num_inference_steps": steps,
            "guidance_scale": guidance,
            "generator": generator,
            "callback_on_step_end": step_callback,
        }

        if use_i2v and image_path:
            init_img = Image.open(image_path).convert("RGB").resize((w, h), Image.Resampling.LANCZOS)
            call_kwargs["image"] = init_img

        with torch.inference_mode():
            out = self._pipe(**call_kwargs)
            frames = out.frames[0]

        on_event({"phase": "encoding", "progress": 0.92, "message": "Encoding H.264 studio MP4…"})
        _export_mp4(frames, output_mp4, thumb_png, fps=spec.fps)

        if torch.backends.mps.is_available():
            try:
                torch.mps.empty_cache()
            except Exception:
                pass

        elapsed = round(time.perf_counter() - t0, 2)
        return {
            "path": str(output_mp4),
            "thumbnail_path": str(thumb_png),
            "width": w,
            "height": h,
            "num_frames": nf,
            "fps": spec.fps,
            "seed": actual_seed,
            "steps": steps,
            "model_id": model_id,
            "duration_sec": elapsed,
        }

    def outpaint(
        self,
        *,
        source_video_path: str,
        prompt: str,
        negative_prompt: str,
        expand_left: float,
        expand_right: float,
        expand_top: float,
        expand_bottom: float,
        full_video: bool,
        max_seconds: Optional[float],
        target_fps: float,
        chunk_frames: int,
        max_long_edge: int,
        steps: int,
        guidance: float,
        feather_px: int,
        preserve_original: bool,
        preserve_audio: bool,
        seed: Optional[int],
        output_mp4: Path,
        thumb_png: Path,
        on_event: Callable[[dict], None],
    ) -> dict:
        """
        Full-length streaming AI Video Outpainting via Wan 2.1 VACE 1.3B:
        - Processes the ENTIRE video (seconds to 10+ minutes) in constant ~40 MB frame RAM
        - Streams finalized chunks directly to H.264 MP4 on disk as each window completes
        - Automatic scene-cut detection prevents ghosting across shot boundaries
        - Frame-accurate tail trimming keeps audio in exact sync across the full runtime
        - Supports graceful mid-render Stop & Save Partial with valid MP4 + audio
        """
        self.clear_cancel()
        t0 = time.perf_counter()

        if not os.path.exists(source_video_path):
            raise FileNotFoundError(f"Source video not found: {source_video_path}")
        if expand_left + expand_right + expand_top + expand_bottom <= 0.01:
            raise ValueError("Set at least one expansion margin > 0% to outpaint.")

        actual_seed = seed if (seed is not None and seed >= 0) else random.randint(0, 2**31 - 1)
        model_id = "wan2.1-vace-1.3b"
        limit_sec = None if full_video else (max_seconds if (max_seconds and max_seconds > 0) else 4.0)

        on_event({"phase": "preparing", "progress": 0.02, "message": "Inspecting full source video stream…"})
        sampler = _StreamingFrameSampler(source_video_path, target_fps=target_fps, max_seconds=limit_sec)

        try:
            target_w, target_h, ox, oy, placed_w, placed_h = _compute_outpaint_geometry(
                src_w=sampler.src_w,
                src_h=sampler.src_h,
                expand_left=expand_left,
                expand_right=expand_right,
                expand_top=expand_top,
                expand_bottom=expand_bottom,
                max_long_edge=max(448, min(832, max_long_edge)),
            )

            seam_erode = 6
            er_l = seam_erode if expand_left > 0.005 else 0
            er_r = seam_erode if expand_right > 0.005 else 0
            er_t = seam_erode if expand_top > 0.005 else 0
            er_b = seam_erode if expand_bottom > 0.005 else 0

            mask_arr = np.full((target_h, target_w), 255, dtype=np.uint8)
            mask_arr[oy + er_t : oy + placed_h - er_b, ox + er_l : ox + placed_w - er_r] = 0
            base_mask_img = Image.fromarray(mask_arr, mode="L")
            solid_keep_mask = Image.new("L", (target_w, target_h), 0)

            alpha_mask = (
                _build_feathered_composite_alpha(
                    target_w=target_w,
                    target_h=target_h,
                    ox=ox,
                    oy=oy,
                    placed_w=placed_w,
                    placed_h=placed_h,
                    feather_px=feather_px,
                    expand_left=expand_left,
                    expand_right=expand_right,
                    expand_top=expand_top,
                    expand_bottom=expand_bottom,
                )
                if preserve_original
                else None
            )

            on_event({"phase": "loading", "progress": 0.04, "message": "Loading Wan 2.1 VACE 1.3B onto Apple Silicon MPS…"})
            self._load(model_id, False, lambda msg: on_event({"phase": "loading", "progress": 0.05, "message": msg}))

            effective_prompt = prompt.strip() or (
                "Seamlessly extend the scene outward with consistent natural lighting, perspective, "
                "camera motion, film grain, and cinematic environmental continuity"
            )
            neg = negative_prompt.strip() or (
                "border, frame, black bars, seam line, sharp edge, split screen, collage, watermark, text, "
                "blurry, distorted, jittery, low quality, flickering, overexposed"
            )

            win_size = max(17, min(33, ((chunk_frames - 1) // 4) * 4 + 1))
            overlap = 5
            step_advance = max(8, win_size - overlap)
            total_f = sampler.total_out_frames

            windows: list[tuple[int, int]] = []
            start = 0
            while start < total_f:
                end = min(total_f, start + win_size)
                windows.append((start, end))
                if end >= total_f:
                    break
                start += step_advance

            num_windows = len(windows)
            total_duration = sampler.effective_duration
            total_steps_all = max(1, num_windows * steps)
            inference_t0 = time.perf_counter()

            output_mp4.parent.mkdir(parents=True, exist_ok=True)
            writer = imageio.get_writer(
                str(output_mp4),
                fps=max(6.0, min(30.0, float(sampler.out_fps))),
                codec="libx264",
                quality=9,
                pixelformat="yuv420p",
                macro_block_size=None,
            )

            written_frames = 0
            saved_thumb = False
            tail_outpainted: list[np.ndarray] = []
            tail_src_rgb: Optional[np.ndarray] = None
            cancelled_early = False

            try:
                for w_idx, (w_start, w_end) in enumerate(windows):
                    if self._cancel_event.is_set():
                        cancelled_early = True
                        break

                    actual_len = w_end - w_start
                    src_chunk = sampler.read_range(w_start, actual_len)
                    if not src_chunk:
                        break
                    actual_len = len(src_chunk)

                    vace_len = ((actual_len - 1) // 4) * 4 + 1
                    if vace_len < actual_len:
                        vace_len += 4
                    if vace_len < 5:
                        vace_len = 5

                    padded_src = list(src_chunk)
                    while len(padded_src) < vace_len:
                        padded_src.append(padded_src[-1])

                    use_overlap = (
                        w_idx > 0
                        and len(tail_outpainted) == overlap
                        and tail_src_rgb is not None
                        and actual_len > overlap
                        and not _is_scene_cut(tail_src_rgb, src_chunk[0])
                    )

                    win_video: list[Image.Image] = []
                    win_masks: list[Image.Image] = []
                    resized_originals: list[np.ndarray] = []

                    for i, rgb_arr in enumerate(padded_src):
                        pil_src = Image.fromarray(rgb_arr).resize((placed_w, placed_h), Image.Resampling.LANCZOS)
                        orig_full = np.zeros((target_h, target_w, 3), dtype=np.float32)
                        orig_full[oy : oy + placed_h, ox : ox + placed_w] = np.asarray(pil_src, dtype=np.float32)
                        resized_originals.append(orig_full)

                        if use_overlap and i < overlap:
                            prev_rgb = np.clip(tail_outpainted[i], 0, 255).astype(np.uint8)
                            win_video.append(Image.fromarray(prev_rgb))
                            win_masks.append(solid_keep_mask)
                        else:
                            canvas = Image.new("RGB", (target_w, target_h), (128, 128, 128))
                            canvas.paste(pil_src, (ox, oy))
                            win_video.append(canvas)
                            win_masks.append(base_mask_img)

                    rendered_sec_before = written_frames / max(1.0, sampler.out_fps)

                    def step_callback(_pipe, step_idx, _timestep, callback_kwargs):
                        cur = step_idx + 1
                        done_now = w_idx * steps + cur
                        frac = 0.06 + 0.90 * (done_now / float(total_steps_all))
                        elapsed_inf = max(0.1, time.perf_counter() - inference_t0)
                        rate = done_now / elapsed_inf
                        rem_steps = max(0, total_steps_all - done_now)
                        eta_sec = rem_steps / rate if rate > 0 else 0.0
                        tc_cur = _format_timecode(
                            rendered_sec_before + (actual_len / max(1.0, sampler.out_fps)) * (cur / max(1, steps))
                        )
                        tc_tot = _format_timecode(total_duration)
                        on_event(
                            {
                                "phase": "denoising",
                                "step": cur,
                                "total_steps": steps,
                                "chunk_index": w_idx + 1,
                                "total_chunks": num_windows,
                                "rendered_sec": round(rendered_sec_before, 1),
                                "total_sec": round(total_duration, 1),
                                "eta_sec": round(eta_sec, 1),
                                "progress": min(0.96, frac),
                                "message": f"Chunk {w_idx + 1}/{num_windows} · {tc_cur} / {tc_tot} · Step {cur}/{steps} · ETA {_format_eta(eta_sec)}",
                            }
                        )
                        return callback_kwargs

                    tc_start = _format_timecode(rendered_sec_before)
                    tc_tot = _format_timecode(total_duration)
                    on_event(
                        {
                            "phase": "denoising",
                            "step": 0,
                            "total_steps": steps,
                            "chunk_index": w_idx + 1,
                            "total_chunks": num_windows,
                            "rendered_sec": round(rendered_sec_before, 1),
                            "total_sec": round(total_duration, 1),
                            "progress": min(0.96, 0.06 + 0.90 * ((w_idx * steps) / float(total_steps_all))),
                            "message": f"Chunk {w_idx + 1}/{num_windows} · {tc_start} / {tc_tot} · Rendering {actual_len}F @ {target_w}×{target_h}…",
                        }
                    )

                    generator = torch.Generator(device="cpu").manual_seed(actual_seed + w_idx)
                    with torch.inference_mode():
                        result = self._pipe(
                            prompt=effective_prompt,
                            negative_prompt=neg,
                            video=win_video,
                            mask=win_masks,
                            conditioning_scale=1.0,
                            height=target_h,
                            width=target_w,
                            num_frames=vace_len,
                            num_inference_steps=steps,
                            guidance_scale=guidance,
                            generator=generator,
                            callback_on_step_end=step_callback,
                        )
                        raw_frames = result.frames[0]

                    chunk_composited: list[np.ndarray] = []
                    for i in range(actual_len):
                        arr = np.asarray(raw_frames[i], dtype=np.float32)
                        if arr.max() <= 1.5:
                            arr = arr * 255.0
                        if arr.shape[0] != target_h or arr.shape[1] != target_w:
                            arr = cv2.resize(arr, (target_w, target_h), interpolation=cv2.INTER_LANCZOS4)
                        if alpha_mask is not None:
                            arr = resized_originals[i] * alpha_mask + arr * (1.0 - alpha_mask)
                        chunk_composited.append(arr)

                    is_last_window = (w_idx == num_windows - 1) or self._cancel_event.is_set()

                    if w_idx == 0:
                        frames_to_write = chunk_composited if is_last_window else chunk_composited[:-overlap]
                    else:
                        blended_overlap: list[np.ndarray] = []
                        if len(tail_outpainted) == overlap:
                            for k in range(min(overlap, len(chunk_composited))):
                                if use_overlap:
                                    a = (k + 1) / float(overlap + 1)
                                    blended_overlap.append((1.0 - a) * tail_outpainted[k] + a * chunk_composited[k])
                                else:
                                    blended_overlap.append(chunk_composited[k])
                        body = chunk_composited[overlap:]
                        combined = blended_overlap + body
                        frames_to_write = combined if is_last_window else combined[:-overlap]

                    for f_arr in frames_to_write:
                        u8 = np.clip(f_arr, 0, 255).astype(np.uint8)
                        if not saved_thumb:
                            Image.fromarray(u8).save(thumb_png, format="PNG")
                            saved_thumb = True
                        writer.append_data(u8)
                        written_frames += 1

                    if not is_last_window and len(chunk_composited) >= overlap:
                        tail_outpainted = chunk_composited[-overlap:]
                        tail_src_rgb = src_chunk[-overlap]
                    else:
                        tail_outpainted = []
                        tail_src_rgb = None

                    del win_video, win_masks, resized_originals, raw_frames, chunk_composited
                    if torch.backends.mps.is_available():
                        try:
                            torch.mps.empty_cache()
                        except Exception:
                            pass
                    gc.collect()

                    if self._cancel_event.is_set():
                        cancelled_early = True
                        break
            finally:
                writer.close()

            if written_frames == 0:
                raise RuntimeError("Cancelled before any video chunk finished rendering.")

            if preserve_audio:
                on_event({"phase": "encoding", "progress": 0.98, "message": "Muxing original audio track…"})
                _mux_audio_if_present(output_mp4, source_video_path)

            elapsed = round(time.perf_counter() - t0, 2)
            return {
                "path": str(output_mp4),
                "thumbnail_path": str(thumb_png),
                "width": target_w,
                "height": target_h,
                "num_frames": written_frames,
                "fps": int(round(sampler.out_fps)),
                "seed": actual_seed,
                "steps": steps,
                "model_id": model_id,
                "duration_sec": elapsed,
                "partial": cancelled_early,
            }
        finally:
            sampler.close()
