<!-- requires: primitives.md -->
<!-- unlocks: ESP, HUD, menu rendering -->
# overlay

## Window creation

```cpp
HWND hwnd = CreateWindowExW(
    WS_EX_TOPMOST | WS_EX_LAYERED | WS_EX_TRANSPARENT,
    L"Static", L"", WS_POPUP,
    0, 0, GetSystemMetrics(SM_CXSCREEN), GetSystemMetrics(SM_CYSCREEN),
    nullptr, nullptr, hInst, nullptr);
SetLayeredWindowAttributes(hwnd, RGB(0,0,0), 0, LWA_COLORKEY);
ShowWindow(hwnd, SW_SHOW);
```

## D3D11 swapchain hook

Hook `IDXGISwapChain::Present` (vtable index 8) via vtable patch or MinHook.
On first call: grab `ID3D11Device` and `ID3D11DeviceContext` from `QueryInterface`,
create render target from back buffer.

```cpp
// Resize: recreate RTV on WM_SIZE or ResizeBuffers
if (pRenderTargetView) { pRenderTargetView->Release(); pRenderTargetView = nullptr; }
pSwapChain->ResizeBuffers(0, 0, 0, DXGI_FORMAT_UNKNOWN, 0);
ID3D11Texture2D* pBackBuffer = nullptr;
pSwapChain->GetBuffer(0, IID_PPV_ARGS(&pBackBuffer));
pDevice->CreateRenderTargetView(pBackBuffer, nullptr, &pRenderTargetView);
pBackBuffer->Release();
```

## ImGui init (D3D11)

```cpp
ImGui::CreateContext();
ImGui_ImplWin32_Init(hwnd);
ImGui_ImplDX11_Init(pDevice, pContext);
// each frame:
ImGui_ImplDX11_NewFrame(); ImGui_ImplWin32_NewFrame(); ImGui::NewFrame();
// ... draw calls ...
ImGui::Render();
pContext->OMSetRenderTargets(1, &pRenderTargetView, nullptr);
ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
```

## World-to-screen

```cpp
bool w2s(const float* viewMatrix, const Vec3& world, Vec2& screen, float W, float H) {
    // column-major MVP: m[0..15]
    float clipX = world.x*viewMatrix[0] + world.y*viewMatrix[4] + world.z*viewMatrix[8]  + viewMatrix[12];
    float clipY = world.x*viewMatrix[1] + world.y*viewMatrix[5] + world.z*viewMatrix[9]  + viewMatrix[13];
    float clipW = world.x*viewMatrix[3] + world.y*viewMatrix[7] + world.z*viewMatrix[11] + viewMatrix[15];
    if (clipW < 0.01f) return false;
    screen.x = (1.f + clipX / clipW) * 0.5f * W;
    screen.y = (1.f - clipY / clipW) * 0.5f * H;
    return true;
}
```

`clipW < 0.01f` guard clips entities behind the camera; always check it.
