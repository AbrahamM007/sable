from __future__ import annotations

import base64
import concurrent.futures
import queue
import threading
import time
import urllib.parse
from pathlib import Path
from typing import Any, Optional

import httpx
from bs4 import BeautifulSoup
from playwright.sync_api import Browser, BrowserContext, Page, Playwright, sync_playwright

APP_SUPPORT = Path.home() / "Library" / "Application Support" / "KORA"
BROWSER_DIR = APP_SUPPORT / "browser"
BROWSER_DIR.mkdir(parents=True, exist_ok=True)
LIVE_VIEWPORT_PNG = BROWSER_DIR / "live_viewport.png"

VIEWPORT_W = 1280
VIEWPORT_H = 800

CURSOR_OVERLAY_JS = """
() => {
  let root = document.getElementById('__kora_cursor_root');
  if (!root) {
    root = document.createElement('div');
    root.id = '__kora_cursor_root';
    root.style.cssText = 'position:fixed;inset:0;pointer-events:none;z-index:2147483647;overflow:hidden;';

    const pointer = document.createElement('div');
    pointer.id = '__kora_cursor_ptr';
    pointer.style.cssText = 'position:fixed;left:640px;top:400px;width:24px;height:24px;transform:translate(-2px,-2px);transition:left 90ms linear,top 90ms linear;filter:drop-shadow(0 2px 6px rgba(0,0,0,0.65));';
    pointer.innerHTML = `<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
      <path d="M3.5 2.5L19.5 11.2L12.2 13.1L9.2 20.5L3.5 2.5Z" fill="#F4F6FA" stroke="#060709" stroke-width="1.6" stroke-linejoin="round"/>
      <circle cx="18.5" cy="18.5" r="3" fill="#47C7FA" stroke="#060709" stroke-width="1"/>
    </svg>`;

    const ring = document.createElement('div');
    ring.id = '__kora_click_ring';
    ring.style.cssText = 'position:fixed;left:640px;top:400px;width:30px;height:30px;border-radius:50%;border:2px solid #47C7FA;background:rgba(71,199,250,0.16);transform:translate(-50%,-50%) scale(0.3);opacity:0;pointer-events:none;';

    root.appendChild(ring);
    root.appendChild(pointer);
    (document.body || document.documentElement).appendChild(root);
  }
}
"""

MOVE_CURSOR_JS = """
([x, y, clicked]) => {
  const ptr = document.getElementById('__kora_cursor_ptr');
  const ring = document.getElementById('__kora_click_ring');
  if (ptr) {
    ptr.style.left = x + 'px';
    ptr.style.top = y + 'px';
  }
  if (ring) {
    ring.style.left = x + 'px';
    ring.style.top = y + 'px';
    if (clicked) {
      ring.style.transition = 'none';
      ring.style.opacity = '0.95';
      ring.style.transform = 'translate(-50%,-50%) scale(1.15)';
    } else {
      ring.style.opacity = '0';
      ring.style.transform = 'translate(-50%,-50%) scale(0.3)';
    }
  }
}
"""

COLLECT_ELEMENTS_JS = """
() => {
  const selectors = [
    'a[href]',
    'button',
    'input:not([type="hidden"])',
    'textarea',
    'select',
    '[role="button"]',
    '[role="link"]',
    '[role="textbox"]',
    '[role="menuitem"]',
    '[role="tab"]',
    '[onclick]'
  ].join(',');

  const nodes = Array.from(document.querySelectorAll(selectors));
  const out = [];
  let idx = 1;

  for (const el of nodes) {
    if (idx > 65) break;
    const rect = el.getBoundingClientRect();
    if (rect.width < 6 || rect.height < 6) continue;
    if (rect.bottom < 0 || rect.top > window.innerHeight || rect.right < 0 || rect.left > window.innerWidth) continue;
    const style = window.getComputedStyle(el);
    if (style.visibility === 'hidden' || style.display === 'none' || parseFloat(style.opacity || '1') < 0.05) continue;

    const tag = el.tagName.toLowerCase();
    const type = (el.getAttribute('type') || '').toLowerCase();
    const role = el.getAttribute('role') || '';
    const aria = el.getAttribute('aria-label') || '';
    const placeholder = el.getAttribute('placeholder') || '';
    const nameAttr = el.getAttribute('name') || '';
    const rawText = (el.innerText || el.value || aria || placeholder || el.getAttribute('title') || nameAttr || '').replace(/\\s+/g, ' ').trim();
    const label = rawText.slice(0, 72);
    const href = tag === 'a' ? (el.href || '').slice(0, 140) : '';

    if (!label && tag !== 'input' && tag !== 'textarea' && tag !== 'select') continue;

    const cx = Math.round(rect.left + rect.width / 2);
    const cy = Math.round(rect.top + rect.height / 2);

    out.push({
      id: idx,
      tag,
      type,
      role,
      label,
      href,
      x: cx,
      y: cy,
      w: Math.round(rect.width),
      h: Math.round(rect.height)
    });
    idx++;
  }
  return out;
}
"""

EXTRACT_PAGE_JS = """
([mode, cssSelector]) => {
  if (mode === 'selector' && cssSelector) {
    const els = Array.from(document.querySelectorAll(cssSelector)).slice(0, 60);
    return els.map((e, i) => `[${i + 1}] ` + (e.innerText || e.getAttribute('href') || e.value || '').replace(/\\s+/g, ' ').trim()).filter(Boolean).join('\\n');
  }
  if (mode === 'links') {
    const links = Array.from(document.querySelectorAll('a[href]')).slice(0, 80);
    return links.map(a => {
      const t = (a.innerText || a.getAttribute('aria-label') || '').replace(/\\s+/g, ' ').trim().slice(0, 70);
      return t ? `- ${t}: ${a.href}` : `- ${a.href}`;
    }).join('\\n');
  }
  if (mode === 'tables') {
    const tables = Array.from(document.querySelectorAll('table')).slice(0, 8);
    if (!tables.length) return 'No HTML tables found on this page.';
    return tables.map((tbl, ti) => {
      const rows = Array.from(tbl.querySelectorAll('tr')).slice(0, 40).map(tr => {
        const cells = Array.from(tr.querySelectorAll('th,td')).map(c => (c.innerText || '').replace(/\\s+/g, ' ').trim().slice(0, 60));
        return '| ' + cells.join(' | ') + ' |';
      });
      return `### Table ${ti + 1}\\n` + rows.join('\\n');
    }).join('\\n\\n');
  }
  // Default: clean readable main text
  const main = document.querySelector('main, article, [role="main"]') || document.body;
  const text = (main ? main.innerText : '').replace(/\\n{3,}/g, '\\n\\n').trim();
  return text.slice(0, 12000);
}
"""


def _unwrap_bing_url(href: str) -> str:
    if "bing.com/ck/a" in href:
        try:
            qs = urllib.parse.parse_qs(urllib.parse.urlparse(href).query)
            u_param = qs.get("u", [""])[0]
            if u_param.startswith("a1"):
                b64 = u_param[2:]
                pad = "=" * ((4 - len(b64) % 4) % 4)
                decoded = base64.urlsafe_b64decode(b64 + pad).decode("utf-8", errors="ignore")
                if decoded.startswith(("http://", "https://")):
                    return decoded
        except Exception:
            pass
    return href


def web_search_ddg(query: str, max_results: int = 8) -> list[dict[str, str]]:
    """Fast keyless web search (Bing HTML primary + DuckDuckGo HTML fallback)."""
    headers = {
        "User-Agent": (
            "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
            "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
        ),
        "Accept-Language": "en-US,en;q=0.9",
    }
    results: list[dict[str, str]] = []

    # Primary: Bing Web Search HTML
    try:
        q_enc = urllib.parse.quote_plus(query)
        with httpx.Client(timeout=12.0, follow_redirects=True, headers=headers) as client:
            resp = client.get(f"https://www.bing.com/search?q={q_enc}&count={max_results + 2}")
            if resp.status_code == 200:
                soup = BeautifulSoup(resp.text, "html.parser")
                for block in soup.select("li.b_algo"):
                    a = block.select_one("h2 a")
                    if not a:
                        continue
                    title = a.get_text(" ", strip=True)
                    href = _unwrap_bing_url(a.get("href") or "")
                    snip_el = block.select_one(".b_caption p") or block.select_one("p")
                    snippet = snip_el.get_text(" ", strip=True) if snip_el else ""
                    if title and href.startswith(("http://", "https://")):
                        results.append({"title": title, "url": href, "snippet": snippet})
                    if len(results) >= max_results:
                        break
    except Exception:
        pass

    if results:
        return results

    # Fallback: DuckDuckGo HTML
    try:
        with httpx.Client(timeout=12.0, follow_redirects=True, headers=headers) as client:
            resp = client.post("https://html.duckduckgo.com/html/", data={"q": query})
            soup = BeautifulSoup(resp.text, "html.parser")
            for block in soup.select(".result"):
                a = block.select_one("a.result__a")
                if not a:
                    continue
                title = a.get_text(" ", strip=True)
                href = a.get("href") or ""
                if "uddg=" in href:
                    qs = urllib.parse.parse_qs(urllib.parse.urlparse(href).query)
                    if "uddg" in qs and qs["uddg"]:
                        href = qs["uddg"][0]
                snippet_el = block.select_one(".result__snippet")
                snippet = snippet_el.get_text(" ", strip=True) if snippet_el else ""
                if title and href:
                    results.append({"title": title, "url": href, "snippet": snippet})
                if len(results) >= max_results:
                    break
    except Exception:
        pass

    return results


class BrowserEngine:
    """Thread-safe Playwright Chromium operator with visible Monolith Chrome cursor & Set-of-Mark indexing."""

    def __init__(self) -> None:
        self._req_q: queue.Queue = queue.Queue()
        self._worker = threading.Thread(target=self._run_loop, name="kora-playwright", daemon=True)
        self._worker.start()

        # State owned strictly by the worker thread
        self._pw: Optional[Playwright] = None
        self._browser: Optional[Browser] = None
        self._context: Optional[BrowserContext] = None
        self._page: Optional[Page] = None
        self._headed: bool = False
        self._cursor_x: int = VIEWPORT_W // 2
        self._cursor_y: int = VIEWPORT_H // 2
        self._last_action: str = "IDLE"
        self._elements: list[dict[str, Any]] = []

    def _call(self, fn, *args, **kwargs):
        fut: concurrent.futures.Future = concurrent.futures.Future()
        self._req_q.put((fn, args, kwargs, fut))
        return fut.result(timeout=60.0)

    def _run_loop(self) -> None:
        while True:
            item = self._req_q.get()
            if item is None:
                self._teardown_sync()
                break
            fn, args, kwargs, fut = item
            try:
                res = fn(*args, **kwargs)
                fut.set_result(res)
            except Exception as exc:
                fut.set_exception(exc)

    def _teardown_sync(self) -> None:
        for obj in (self._context, self._browser, self._pw):
            if obj is not None:
                try:
                    obj.close() if hasattr(obj, "close") else obj.stop()
                except Exception:
                    pass
        self._page = None
        self._context = None
        self._browser = None
        self._pw = None

    def _ensure_page(self, headed: Optional[bool] = None) -> Page:
        want_headed = self._headed if headed is None else headed
        if self._page is not None and not self._page.is_closed() and want_headed == self._headed:
            return self._page

        cur_url = None
        if self._page is not None and not self._page.is_closed():
            try:
                cur_url = self._page.url
            except Exception:
                cur_url = None

        self._teardown_sync()
        self._headed = want_headed
        self._pw = sync_playwright().start()
        self._browser = self._pw.chromium.launch(
            headless=not self._headed,
            args=["--disable-blink-features=AutomationControlled"],
        )
        self._context = self._browser.new_context(
            viewport={"width": VIEWPORT_W, "height": VIEWPORT_H},
            device_scale_factor=1.5,
            user_agent=(
                "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
                "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
            ),
        )
        self._page = self._context.new_page()
        self._page.set_default_timeout(20000)
        if cur_url and cur_url.startswith("http"):
            try:
                self._page.goto(cur_url, wait_until="domcontentloaded", timeout=20000)
            except Exception:
                pass
        return self._page

    def _render_cursor(self, page: Page, x: int, y: int, clicked: bool = False) -> None:
        try:
            page.evaluate(CURSOR_OVERLAY_JS)
            page.evaluate(MOVE_CURSOR_JS, [x, y, clicked])
        except Exception:
            pass

    def _snapshot(self, page: Page, clicked: bool = False, include_text: bool = True) -> dict[str, Any]:
        self._render_cursor(page, self._cursor_x, self._cursor_y, clicked=clicked)
        try:
            elements = page.evaluate(COLLECT_ELEMENTS_JS)
        except Exception:
            elements = []
        self._elements = elements or []

        try:
            title = page.title()
        except Exception:
            title = ""

        url = page.url or "about:blank"
        try:
            page.screenshot(path=str(LIVE_VIEWPORT_PNG), type="png", timeout=10000)
            shot_path = str(LIVE_VIEWPORT_PNG)
        except Exception:
            shot_path = ""

        text_preview = ""
        if include_text:
            try:
                text_preview = page.evaluate(EXTRACT_PAGE_JS, ["summary", ""])[:4500]
            except Exception:
                text_preview = ""

        return {
            "url": url,
            "title": title,
            "headed": self._headed,
            "cursor_x": self._cursor_x,
            "cursor_y": self._cursor_y,
            "last_action": self._last_action,
            "viewport_width": VIEWPORT_W,
            "viewport_height": VIEWPORT_H,
            "screenshot_path": shot_path,
            "timestamp": time.time(),
            "elements": self._elements,
            "text_preview": text_preview,
        }

    # MARK: - Public Thread-Safe API
    def state(self) -> dict[str, Any]:
        return self._call(self._state_sync)

    def _state_sync(self) -> dict[str, Any]:
        if self._page is None or self._page.is_closed():
            return {
                "url": "about:blank",
                "title": "Browser Standby",
                "headed": self._headed,
                "cursor_x": self._cursor_x,
                "cursor_y": self._cursor_y,
                "last_action": "STANDBY",
                "viewport_width": VIEWPORT_W,
                "viewport_height": VIEWPORT_H,
                "screenshot_path": str(LIVE_VIEWPORT_PNG) if LIVE_VIEWPORT_PNG.exists() else "",
                "timestamp": time.time(),
                "elements": [],
                "text_preview": "",
            }
        return self._snapshot(self._page, clicked=False, include_text=False)

    def set_headed(self, headed: bool) -> dict[str, Any]:
        return self._call(self._set_headed_sync, headed)

    def _set_headed_sync(self, headed: bool) -> dict[str, Any]:
        page = self._ensure_page(headed=headed)
        self._last_action = "VISIBLE CHROMIUM WINDOW" if headed else "EMBEDDED VIEWPORT"
        return self._snapshot(page, clicked=False, include_text=False)

    def open_url(self, url: str) -> dict[str, Any]:
        return self._call(self._open_url_sync, url)

    def _open_url_sync(self, url: str) -> dict[str, Any]:
        target = url.strip()
        if not target.startswith(("http://", "https://")):
            target = "https://" + target
        page = self._ensure_page()
        page.goto(target, wait_until="domcontentloaded", timeout=25000)
        try:
            page.wait_for_load_state("networkidle", timeout=3500)
        except Exception:
            pass
        self._last_action = f"NAVIGATED · {target[:56]}"
        return self._snapshot(page, clicked=False, include_text=True)

    def go_back(self) -> dict[str, Any]:
        return self._call(self._go_back_sync)

    def _go_back_sync(self) -> dict[str, Any]:
        page = self._ensure_page()
        try:
            page.go_back(wait_until="domcontentloaded", timeout=10000)
        except Exception:
            pass
        self._last_action = "BACK"
        return self._snapshot(page, clicked=False, include_text=True)

    def reload(self) -> dict[str, Any]:
        return self._call(self._reload_sync)

    def _reload_sync(self) -> dict[str, Any]:
        page = self._ensure_page()
        try:
            page.reload(wait_until="domcontentloaded", timeout=15000)
        except Exception:
            pass
        self._last_action = "RELOAD"
        return self._snapshot(page, clicked=False, include_text=True)

    def _resolve_target_coords(
        self,
        page: Page,
        element_id: Optional[int],
        text: Optional[str],
        selector: Optional[str],
        x: Optional[int],
        y: Optional[int],
    ) -> tuple[int, int, str]:
        if element_id is not None:
            for el in self._elements:
                if int(el["id"]) == int(element_id):
                    return int(el["x"]), int(el["y"]), el.get("label") or f"#{element_id}"

        if selector:
            loc = page.locator(selector).first
            box = loc.bounding_box(timeout=4000)
            if box:
                return int(box["x"] + box["width"] / 2), int(box["y"] + box["height"] / 2), selector

        if text:
            # First try matching cached elements by case-insensitive label
            q = text.strip().lower()
            for el in self._elements:
                if q in (el.get("label") or "").lower():
                    return int(el["x"]), int(el["y"]), el.get("label") or text
            # Fallback to Playwright visible text locator
            loc = page.get_by_text(text, exact=False).first
            box = loc.bounding_box(timeout=4000)
            if box:
                return int(box["x"] + box["width"] / 2), int(box["y"] + box["height"] / 2), text

        if x is not None and y is not None:
            return max(0, min(VIEWPORT_W - 1, int(x))), max(0, min(VIEWPORT_H - 1, int(y))), f"({x}, {y})"

        raise ValueError("Provide element_id, text, selector, or (x, y) coordinates.")

    def move_cursor(
        self,
        *,
        element_id: Optional[int] = None,
        text: Optional[str] = None,
        selector: Optional[str] = None,
        x: Optional[int] = None,
        y: Optional[int] = None,
    ) -> dict[str, Any]:
        return self._call(self._move_cursor_sync, element_id, text, selector, x, y)

    def _move_cursor_sync(self, element_id, text, selector, x, y) -> dict[str, Any]:
        page = self._ensure_page()
        tx, ty, desc = self._resolve_target_coords(page, element_id, text, selector, x, y)
        self._render_cursor(page, self._cursor_x, self._cursor_y, clicked=False)
        page.mouse.move(tx, ty, steps=16)
        self._cursor_x, self._cursor_y = tx, ty
        self._render_cursor(page, tx, ty, clicked=False)
        time.sleep(0.18)
        self._last_action = f"HOVER · {desc} ({tx}, {ty})"
        return self._snapshot(page, clicked=False, include_text=False)

    def click(
        self,
        *,
        element_id: Optional[int] = None,
        text: Optional[str] = None,
        selector: Optional[str] = None,
        x: Optional[int] = None,
        y: Optional[int] = None,
    ) -> dict[str, Any]:
        return self._call(self._click_sync, element_id, text, selector, x, y)

    def _click_sync(self, element_id, text, selector, x, y) -> dict[str, Any]:
        page = self._ensure_page()
        tx, ty, desc = self._resolve_target_coords(page, element_id, text, selector, x, y)
        self._render_cursor(page, self._cursor_x, self._cursor_y, clicked=False)
        page.mouse.move(tx, ty, steps=14)
        self._cursor_x, self._cursor_y = tx, ty
        self._render_cursor(page, tx, ty, clicked=True)
        page.mouse.click(tx, ty)
        try:
            page.wait_for_load_state("domcontentloaded", timeout=3000)
        except Exception:
            pass
        time.sleep(0.35)
        self._last_action = f"CLICK · {desc} ({tx}, {ty})"
        return self._snapshot(page, clicked=True, include_text=True)

    def type_text(
        self,
        *,
        content: str,
        element_id: Optional[int] = None,
        text: Optional[str] = None,
        selector: Optional[str] = None,
        x: Optional[int] = None,
        y: Optional[int] = None,
        press_enter: bool = True,
        clear_first: bool = True,
    ) -> dict[str, Any]:
        return self._call(self._type_sync, content, element_id, text, selector, x, y, press_enter, clear_first)

    def _type_sync(self, content, element_id, text, selector, x, y, press_enter, clear_first) -> dict[str, Any]:
        page = self._ensure_page()
        if any(v is not None for v in (element_id, text, selector, x)):
            tx, ty, desc = self._resolve_target_coords(page, element_id, text, selector, x, y)
            page.mouse.move(tx, ty, steps=12)
            self._cursor_x, self._cursor_y = tx, ty
            self._render_cursor(page, tx, ty, clicked=True)
            page.mouse.click(tx, ty)
        else:
            desc = "focused field"

        if clear_first:
            page.keyboard.press("Meta+A")
            page.keyboard.press("Backspace")

        page.keyboard.type(content, delay=22)
        if press_enter:
            page.keyboard.press("Enter")
            try:
                page.wait_for_load_state("domcontentloaded", timeout=4000)
            except Exception:
                pass
            time.sleep(0.45)

        self._last_action = f"TYPE '{content[:32]}' → {desc}"
        return self._snapshot(page, clicked=False, include_text=True)

    def scroll(self, delta_y: int = 520) -> dict[str, Any]:
        return self._call(self._scroll_sync, delta_y)

    def _scroll_sync(self, delta_y: int) -> dict[str, Any]:
        page = self._ensure_page()
        page.mouse.move(self._cursor_x, self._cursor_y)
        page.mouse.wheel(0, int(delta_y))
        time.sleep(0.30)
        direction = "DOWN" if delta_y >= 0 else "UP"
        self._last_action = f"SCROLL {direction} · {abs(delta_y)}px"
        return self._snapshot(page, clicked=False, include_text=True)

    def extract(self, mode: str = "summary", selector: str = "") -> dict[str, Any]:
        return self._call(self._extract_sync, mode, selector)

    def _extract_sync(self, mode: str, selector: str) -> dict[str, Any]:
        page = self._ensure_page()
        data = page.evaluate(EXTRACT_PAGE_JS, [mode, selector])
        self._last_action = f"EXTRACT · {mode.upper()}"
        snap = self._snapshot(page, clicked=False, include_text=False)
        snap["extracted"] = data
        return snap

    def shutdown(self) -> None:
        try:
            self._req_q.put(None)
        except Exception:
            pass
