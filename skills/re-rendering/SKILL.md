---
name: re-rendering
description: Overlay rendering backends beyond D3D11  -  D3D9 EndScene hook, D3D12 ExecuteCommandLists / Present hook with resource transitions, Vulkan QueuePresentKHR + layer injection, OpenGL wglSwapBuffers hook. ImGui backends for each. Load when the target is not a D3D11 game and an external overlay is not acceptable (internal overlay required).
---

# re-rendering

Rules from shim-persona apply. See `skills/game-re/references/rendering.md`.

## Backend fingerprint

| Game stack | Backend | Hook point | ImGui backend |
|---|---|---|---|
| Source 1 (CS:GO legacy, TF2, Apex) | D3D9 | `IDirect3DDevice9::EndScene` vtable [42] | `imgui_impl_dx9` |
| Source 2 (CS2, Deadlock, Dota 2) | D3D11 | `IDXGISwapChain::Present` [8] | `imgui_impl_dx11` |
| Modern Unity (URP, HDRP) | D3D11 / D3D12 / Vulkan | varies per build; check `Graphics.activeTier` | match backend |
| UE4 default | D3D11 | `Present` [8] | `imgui_impl_dx11` |
| UE5 default | D3D12 | `IDXGISwapChain3::Present` [8] + `ExecuteCommandLists` [54] | `imgui_impl_dx12` |
| VR / newer titles | Vulkan | `vkQueuePresentKHR` | `imgui_impl_vulkan` |
| Minecraft Java | OpenGL (LWJGL) | `wglSwapBuffers` | `imgui_impl_opengl3` |
| Older RTS, ports | OpenGL | same | same |

## Detect backend at runtime

```cpp
// Walk loaded modules, first match wins:
if (GetModuleHandleA("d3d12.dll"))  return RENDER_D3D12;
if (GetModuleHandleA("vulkan-1.dll")) return RENDER_VULKAN;
if (GetModuleHandleA("d3d11.dll"))  return RENDER_D3D11;
if (GetModuleHandleA("d3d9.dll"))   return RENDER_D3D9;
if (GetModuleHandleA("opengl32.dll")) return RENDER_OPENGL;
return RENDER_UNKNOWN;
```

See `references/rendering.md` for each backend's complete hook skeleton.
