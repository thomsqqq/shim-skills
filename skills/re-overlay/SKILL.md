---
name: re-overlay
description: Overlay rendering  -  layered WS_EX_TRANSPARENT top-most windows, DXGI swapchain hook via vtable, D3D11 render target creation and resize, Dear ImGui backend init, world-to-screen projection with clipW guard. Load when the task is drawing on top of another process (ESP, HUD, menu).
---

# re-overlay

Rules from shim-persona apply. See `skills/game-re/references/overlay.md` for the full set.

## When to load

- "overlay window", "draw on top", "ESP", "HUD", "ImGui menu"
- "world to screen", "w2s", "projection matrix"
- "hook Present", "DXGI vtable"

## Produces

`CreateWindowExW` with `WS_EX_TOPMOST | WS_EX_LAYERED | WS_EX_TRANSPARENT`, `SetLayeredWindowAttributes`
with color key. Swapchain resize: release RTV, `ResizeBuffers(0,0,0,DXGI_FORMAT_UNKNOWN,0)`, recreate.
w2s with `clipW < 0.01f` guard.
