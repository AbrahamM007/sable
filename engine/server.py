from __future__ import annotations

import asyncio
import json
import os
import queue
import threading
import time
import uuid
from pathlib import Path
from typing import Optional

import psutil
import torch
import uvicorn
from fastapi import FastAPI, HTTPException
from fastapi.responses import StreamingResponse
from huggingface_hub import snapshot_download
from pydantic import BaseModel, Field

from browser_engine import BrowserEngine, web_search_ddg
from image_engine import IMAGE_MODELS, ImageEngine, inspect_cached_repos
from video_engine import VIDEO_MODELS, VideoEngine, probe_video

APP_SUPPORT = Path.home() / "Library" / "Application Support" / "KORA"
IMAGES_DIR = APP_SUPPORT / "images"
VIDEOS_DIR = APP_SUPPORT / "videos"
PREVIEWS_DIR = APP_SUPPORT / "previews"
IMAGES_DIR.mkdir(parents=True, exist_ok=True)
VIDEOS_DIR.mkdir(parents=True, exist_ok=True)
PREVIEWS_DIR.mkdir(parents=True, exist_ok=True)

app = FastAPI(title="KORA Local Silicon Media Engine", version="1.2.0")

image_engine = ImageEngine()
video_engine = VideoEngine()
browser_engine = BrowserEngine()
_gen_lock = threading.Lock()
_busy_task: Optional[str] = None


def _acquire_gen_lock_with_status(q: queue.Queue, label: str) -> None:
    """Acquire _gen_lock while streaming clear waiting status events if a prior job is finishing."""
    if _gen_lock.acquire(blocking=False):
        return
    waited = 0
    while True:
        current = _busy_task or "previous task"
        q.put(
            {
                "phase": "waiting",
                "progress": 0.02,
                "message": f"Waiting for {current} to finish freeing Apple Silicon GPU memory ({waited}s)…",
            }
        )
        if _gen_lock.acquire(timeout=1.0):
            return
        waited += 1


class ImageGenRequest(BaseModel):
    model_id: str = "flux2-klein-4b"
    prompt: str
    width: int = 1024
    height: int = 1024
    steps: int = 4
    guidance: float = 1.0
    seed: Optional[int] = None
    image_path: Optional[str] = None
    image_paths: Optional[list[str]] = None
    image_strength: Optional[float] = 0.55
    reference_mode: str = "inspo"


class VideoGenRequest(BaseModel):
    model_id: str = "wan2.1-t2v-1.3b"
    prompt: str
    negative_prompt: str = ""
    width: int = 480
    height: int = 320
    num_frames: int = 17
    steps: int = 20
    guidance: float = 5.0
    seed: Optional[int] = None
    image_path: Optional[str] = None


class VideoProbeRequest(BaseModel):
    video_path: str


class VideoOutpaintRequest(BaseModel):
    source_video_path: str
    prompt: str = ""
    negative_prompt: str = ""
    expand_left: float = 0.25
    expand_right: float = 0.25
    expand_top: float = 0.0
    expand_bottom: float = 0.0
    full_video: bool = True
    max_seconds: Optional[float] = None
    target_fps: float = 16.0
    chunk_frames: int = 29
    max_long_edge: int = 640
    steps: int = 16
    guidance: float = 5.0
    feather_px: int = 12
    preserve_original: bool = True
    preserve_audio: bool = True
    seed: Optional[int] = None


class DownloadModelRequest(BaseModel):
    model_id: str
    kind: str = Field(..., pattern="^(image|video)$")


class WebSearchRequest(BaseModel):
    query: str
    max_results: int = 8


class BrowserOpenRequest(BaseModel):
    url: str


class BrowserCursorRequest(BaseModel):
    element_id: Optional[int] = None
    text: Optional[str] = None
    selector: Optional[str] = None
    x: Optional[int] = None
    y: Optional[int] = None


class BrowserTypeRequest(BaseModel):
    content: str
    element_id: Optional[int] = None
    text: Optional[str] = None
    selector: Optional[str] = None
    x: Optional[int] = None
    y: Optional[int] = None
    press_enter: bool = True
    clear_first: bool = True


class BrowserScrollRequest(BaseModel):
    delta_y: int = 520


class BrowserExtractRequest(BaseModel):
    mode: str = "summary"
    selector: str = ""


class BrowserModeRequest(BaseModel):
    headed: bool = False


def _sse(payload: dict) -> str:
    return f"data: {json.dumps(payload)}\n\n"


@app.get("/health")
def health() -> dict:
    vm = psutil.virtual_memory()
    return {
        "status": "ok",
        "mlx_available": True,
        "mps_available": bool(torch.backends.mps.is_available()),
        "loaded_image_model": image_engine.loaded_model_id,
        "loaded_video_model": video_engine.loaded_model_id,
        "busy": _busy_task is not None,
        "busy_task": _busy_task,
        "memory_used_gb": round(vm.used / (1024 ** 3), 2),
        "memory_total_gb": round(vm.total / (1024 ** 3), 2),
        "memory_percent": vm.percent,
        "pid": os.getpid(),
    }


@app.get("/models")
def list_models() -> dict:
    cached = inspect_cached_repos()
    images = []
    for spec in IMAGE_MODELS.values():
        disk_gb = max((cached.get(r, 0.0) for r in spec.cache_repos), default=0.0)
        images.append(
            {
                "id": spec.id,
                "name": spec.name,
                "subtitle": spec.subtitle,
                "repo_id": spec.repo_id,
                "default_steps": spec.default_steps,
                "default_guidance": spec.default_guidance,
                "est_ram_gb": spec.est_ram_gb,
                "est_disk_gb": spec.est_disk_gb,
                "installed": disk_gb > 0.1,
                "disk_gb": disk_gb,
                "loaded": image_engine.loaded_model_id == spec.id,
                "recommended": spec.recommended,
            }
        )

    videos = []
    for spec in VIDEO_MODELS.values():
        disk_gb = cached.get(spec.repo_id, 0.0)
        videos.append(
            {
                "id": spec.id,
                "name": spec.name,
                "subtitle": spec.subtitle,
                "repo_id": spec.repo_id,
                "supports_i2v": spec.supports_i2v,
                "supports_outpaint": spec.supports_outpaint,
                "default_width": spec.default_width,
                "default_height": spec.default_height,
                "default_frames": spec.default_frames,
                "default_steps": spec.default_steps,
                "fps": spec.fps,
                "est_ram_gb": spec.est_ram_gb,
                "est_disk_gb": spec.est_disk_gb,
                "installed": disk_gb > 0.1,
                "disk_gb": disk_gb,
                "loaded": video_engine.loaded_model_id == spec.id,
                "recommended": spec.recommended,
            }
        )

    return {"images": images, "videos": videos}


@app.post("/unload")
def unload_all() -> dict:
    global _busy_task
    with _gen_lock:
        _busy_task = "memory cleanup"
        try:
            image_engine.unload()
            video_engine.unload()
        finally:
            _busy_task = None
    return {"status": "unloaded"}


@app.post("/image/cancel")
def cancel_image() -> dict:
    image_engine.request_cancel()
    return {"status": "cancelling"}


@app.post("/outpaint/cancel")
def cancel_outpaint() -> dict:
    video_engine.request_cancel()
    return {"status": "cancelling"}


@app.post("/video/probe")
def video_probe(req: VideoProbeRequest) -> dict:
    try:
        preview_file = PREVIEWS_DIR / f"probe_{uuid.uuid4().hex[:8]}.png"
        return probe_video(req.video_path, preview_file)
    except Exception as exc:
        raise HTTPException(status_code=400, detail=str(exc))


# MARK: - Codex Live Web Search & Browser Automation Endpoints
@app.post("/web/search")
def web_search(req: WebSearchRequest) -> dict:
    try:
        return {"query": req.query, "results": web_search_ddg(req.query, max_results=req.max_results)}
    except Exception as exc:
        raise HTTPException(status_code=500, detail=str(exc))


@app.get("/browser/state")
def browser_state() -> dict:
    return browser_engine.state()


@app.post("/browser/mode")
def browser_mode(req: BrowserModeRequest) -> dict:
    try:
        return browser_engine.set_headed(req.headed)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=str(exc))


@app.post("/browser/open")
def browser_open(req: BrowserOpenRequest) -> dict:
    try:
        return browser_engine.open_url(req.url)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=str(exc))


@app.post("/browser/back")
def browser_back() -> dict:
    return browser_engine.go_back()


@app.post("/browser/reload")
def browser_reload() -> dict:
    return browser_engine.reload()


@app.post("/browser/move")
def browser_move(req: BrowserCursorRequest) -> dict:
    try:
        return browser_engine.move_cursor(
            element_id=req.element_id,
            text=req.text,
            selector=req.selector,
            x=req.x,
            y=req.y,
        )
    except Exception as exc:
        raise HTTPException(status_code=400, detail=str(exc))


@app.post("/browser/click")
def browser_click(req: BrowserCursorRequest) -> dict:
    try:
        return browser_engine.click(
            element_id=req.element_id,
            text=req.text,
            selector=req.selector,
            x=req.x,
            y=req.y,
        )
    except Exception as exc:
        raise HTTPException(status_code=400, detail=str(exc))


@app.post("/browser/type")
def browser_type(req: BrowserTypeRequest) -> dict:
    try:
        return browser_engine.type_text(
            content=req.content,
            element_id=req.element_id,
            text=req.text,
            selector=req.selector,
            x=req.x,
            y=req.y,
            press_enter=req.press_enter,
            clear_first=req.clear_first,
        )
    except Exception as exc:
        raise HTTPException(status_code=400, detail=str(exc))


@app.post("/browser/scroll")
def browser_scroll(req: BrowserScrollRequest) -> dict:
    try:
        return browser_engine.scroll(delta_y=req.delta_y)
    except Exception as exc:
        raise HTTPException(status_code=400, detail=str(exc))


@app.post("/browser/extract")
def browser_extract(req: BrowserExtractRequest) -> dict:
    try:
        return browser_engine.extract(mode=req.mode, selector=req.selector)
    except Exception as exc:
        raise HTTPException(status_code=400, detail=str(exc))


@app.post("/models/download")
async def download_model(req: DownloadModelRequest):
    if req.kind == "image":
        spec = IMAGE_MODELS.get(req.model_id)
    else:
        spec = VIDEO_MODELS.get(req.model_id)

    if spec is None:
        async def err_stream():
            yield _sse({"phase": "error", "message": f"Unknown {req.kind} model: {req.model_id}"})
        return StreamingResponse(err_stream(), media_type="text/event-stream")

    q: queue.Queue = queue.Queue()

    def worker():
        try:
            q.put({"phase": "downloading", "progress": 0.10, "message": f"Fetching {spec.name} weights locally…"})
            if req.kind == "image":
                image_engine._load(req.model_id, lambda msg: q.put({"phase": "downloading", "progress": 0.45, "message": msg}))
                image_engine.unload()
            else:
                snapshot_download(repo_id=spec.repo_id)
            q.put({"phase": "complete", "progress": 1.0, "message": f"{spec.name} cached locally."})
        except Exception as exc:
            q.put({"phase": "error", "message": str(exc)})
        finally:
            q.put(None)

    threading.Thread(target=worker, daemon=True).start()

    async def stream():
        loop = asyncio.get_running_loop()
        while True:
            item = await loop.run_in_executor(None, q.get)
            if item is None:
                break
            yield _sse(item)

    return StreamingResponse(stream(), media_type="text/event-stream")


@app.post("/generate/image")
async def generate_image(req: ImageGenRequest):
    q: queue.Queue = queue.Queue()
    file_id = f"kora_img_{int(time.time())}_{uuid.uuid4().hex[:6]}"
    out_path = IMAGES_DIR / f"{file_id}.png"

    def worker():
        global _busy_task
        _acquire_gen_lock_with_status(q, "image")
        _busy_task = "image render"
        try:
            if video_engine.loaded_model_id is not None:
                q.put({"phase": "handoff", "progress": 0.03, "message": "Releasing video weights from unified memory…"})
                video_engine.unload()

            result = image_engine.generate(
                model_id=req.model_id,
                prompt=req.prompt,
                width=req.width,
                height=req.height,
                steps=req.steps,
                guidance=req.guidance,
                seed=req.seed,
                output_path=out_path,
                image_path=req.image_path,
                image_paths=req.image_paths,
                image_strength=req.image_strength,
                reference_mode=req.reference_mode,
                on_event=lambda ev: q.put(ev),
            )
            q.put({"phase": "complete", "progress": 1.0, "message": "Synthesis complete", "result": result})
        except Exception as exc:
            q.put({"phase": "error", "message": str(exc)})
        finally:
            _busy_task = None
            _gen_lock.release()
            q.put(None)

    threading.Thread(target=worker, daemon=True).start()

    async def stream():
        loop = asyncio.get_running_loop()
        while True:
            item = await loop.run_in_executor(None, q.get)
            if item is None:
                break
            yield _sse(item)

    return StreamingResponse(stream(), media_type="text/event-stream")


@app.post("/generate/video")
async def generate_video(req: VideoGenRequest):
    q: queue.Queue = queue.Queue()
    file_id = f"kora_vid_{int(time.time())}_{uuid.uuid4().hex[:6]}"
    out_mp4 = VIDEOS_DIR / f"{file_id}.mp4"
    thumb_png = VIDEOS_DIR / f"{file_id}.png"

    def worker():
        global _busy_task
        _acquire_gen_lock_with_status(q, "video")
        _busy_task = "video render"
        try:
            if image_engine.loaded_model_id is not None:
                q.put({"phase": "handoff", "progress": 0.02, "message": "Releasing image weights from unified memory…"})
                image_engine.unload()

            result = video_engine.generate(
                model_id=req.model_id,
                prompt=req.prompt,
                negative_prompt=req.negative_prompt,
                width=req.width,
                height=req.height,
                num_frames=req.num_frames,
                steps=req.steps,
                guidance=req.guidance,
                seed=req.seed,
                output_mp4=out_mp4,
                thumb_png=thumb_png,
                image_path=req.image_path,
                on_event=lambda ev: q.put(ev),
            )
            q.put({"phase": "complete", "progress": 1.0, "message": "Video render complete", "result": result})
        except Exception as exc:
            q.put({"phase": "error", "message": str(exc)})
        finally:
            _busy_task = None
            _gen_lock.release()
            q.put(None)

    threading.Thread(target=worker, daemon=True).start()

    async def stream():
        loop = asyncio.get_running_loop()
        while True:
            item = await loop.run_in_executor(None, q.get)
            if item is None:
                break
            yield _sse(item)

    return StreamingResponse(stream(), media_type="text/event-stream")


@app.post("/outpaint/video")
async def outpaint_video(req: VideoOutpaintRequest):
    q: queue.Queue = queue.Queue()
    file_id = f"kora_outpaint_{int(time.time())}_{uuid.uuid4().hex[:6]}"
    out_mp4 = VIDEOS_DIR / f"{file_id}.mp4"
    thumb_png = VIDEOS_DIR / f"{file_id}.png"

    def worker():
        with _gen_lock:
            try:
                if image_engine.loaded_model_id is not None:
                    q.put({"phase": "handoff", "progress": 0.02, "message": "Releasing image weights from unified memory…"})
                    image_engine.unload()

                result = video_engine.outpaint(
                    source_video_path=req.source_video_path,
                    prompt=req.prompt,
                    negative_prompt=req.negative_prompt,
                    expand_left=req.expand_left,
                    expand_right=req.expand_right,
                    expand_top=req.expand_top,
                    expand_bottom=req.expand_bottom,
                    full_video=req.full_video,
                    max_seconds=req.max_seconds,
                    target_fps=req.target_fps,
                    chunk_frames=req.chunk_frames,
                    max_long_edge=req.max_long_edge,
                    steps=req.steps,
                    guidance=req.guidance,
                    feather_px=req.feather_px,
                    preserve_original=req.preserve_original,
                    preserve_audio=req.preserve_audio,
                    seed=req.seed,
                    output_mp4=out_mp4,
                    thumb_png=thumb_png,
                    on_event=lambda ev: q.put(ev),
                )
                msg = "Saved partial outpainted video" if result.get("partial") else "Full video outpaint complete"
                q.put({"phase": "complete", "progress": 1.0, "message": msg, "result": result})
            except Exception as exc:
                q.put({"phase": "error", "message": str(exc)})
            finally:
                q.put(None)

    threading.Thread(target=worker, daemon=True).start()

    async def stream():
        loop = asyncio.get_running_loop()
        while True:
            item = await loop.run_in_executor(None, q.get)
            if item is None:
                break
            yield _sse(item)

    return StreamingResponse(stream(), media_type="text/event-stream")


if __name__ == "__main__":
    port = int(os.environ.get("KORA_ENGINE_PORT", "8742"))
    uvicorn.run(app, host="127.0.0.1", port=port, log_level="warning")
