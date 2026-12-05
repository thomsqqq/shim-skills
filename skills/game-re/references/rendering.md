<!-- requires: primitives.md -->
<!-- unlocks: internal overlay on any backend -->
# rendering

Covers D3D9, D3D11 (see also `overlay.md`), D3D12, Vulkan, OpenGL. For each: hook point, resize path, ImGui init.

## D3D9  -  Source 1 (CS:GO legacy, TF2, Apex via Titanfall engine)

Hook point: `IDirect3DDevice9::EndScene` (vtable index 42) or `Present` (index 17).

```cpp
#include <d3d9.h>
#pragma comment(lib, "d3d9.lib")

typedef HRESULT (WINAPI* EndScene_t)(IDirect3DDevice9*);
static EndScene_t oEndScene = nullptr;

HRESULT WINAPI hkEndScene(IDirect3DDevice9* dev) {
    static bool init = false;
    if (!init) {
        ImGui::CreateContext();
        ImGui_ImplWin32_Init(FindWindowA(nullptr, "Game"));  // FILL: window title
        ImGui_ImplDX9_Init(dev);
        init = true;
    }
    ImGui_ImplDX9_NewFrame();
    ImGui_ImplWin32_NewFrame();
    ImGui::NewFrame();
    // ... draw ...
    ImGui::Render();
    ImGui_ImplDX9_RenderDrawData(ImGui::GetDrawData());
    return oEndScene(dev);
}
```

Reset handling: hook `Reset` (index 16), call `ImGui_ImplDX9_InvalidateDeviceObjects()` before, `ImGui_ImplDX9_CreateDeviceObjects()` after.

Vtable extraction (dummy device):
```cpp
IDirect3D9* d3d = Direct3DCreate9(D3D_SDK_VERSION);
D3DPRESENT_PARAMETERS pp{}; pp.Windowed = TRUE; pp.SwapEffect = D3DSWAPEFFECT_DISCARD; pp.hDeviceWindow = GetDesktopWindow();
IDirect3DDevice9* dev = nullptr;
d3d->CreateDevice(D3DADAPTER_DEFAULT, D3DDEVTYPE_HAL, pp.hDeviceWindow, D3DCREATE_SOFTWARE_VERTEXPROCESSING, &pp, &dev);
void** vt = *reinterpret_cast<void***>(dev);
void* endScene = vt[42];
// patch vtable at [42] (if not game-side protected) or use MinHook on endScene
```

Build: `cl /std:c++20 /O2 /LD dllmain.cpp /link d3d9.lib /OUT:hook.dll`. First failure point: certains jeux rebindent la vtable à chaque frame  -  hook la fonction elle-même via trampoline.

## D3D12  -  UE5, modern engines

Hook points: `IDXGISwapChain3::Present` [8] + `ID3D12CommandQueue::ExecuteCommandLists` [54] (to catch the command queue; needed to render into the swapchain).

```cpp
#include <d3d12.h>
#include <dxgi1_4.h>
#pragma comment(lib, "d3d12.lib")
#pragma comment(lib, "dxgi.lib")

static ID3D12CommandQueue*          g_cq      = nullptr;
static ID3D12Device*                g_dev     = nullptr;
static ID3D12DescriptorHeap*        g_rtvHeap = nullptr;
static ID3D12DescriptorHeap*        g_srvHeap = nullptr;

struct FrameCtx {
    ID3D12CommandAllocator* alloc;
    ID3D12Resource*         rt;
    D3D12_CPU_DESCRIPTOR_HANDLE rtvHandle;
};
static FrameCtx g_frames[3]{};
static UINT g_frameCount = 0;

typedef void (STDMETHODCALLTYPE* ExecCL_t)(ID3D12CommandQueue*, UINT, ID3D12CommandList* const*);
static ExecCL_t oExecCL = nullptr;

void STDMETHODCALLTYPE hkExecCL(ID3D12CommandQueue* q, UINT n, ID3D12CommandList* const* lists) {
    if (!g_cq) g_cq = q;
    oExecCL(q, n, lists);
}

typedef HRESULT (STDMETHODCALLTYPE* Present_t)(IDXGISwapChain3*, UINT, UINT);
static Present_t oPresent = nullptr;

HRESULT STDMETHODCALLTYPE hkPresent(IDXGISwapChain3* sc, UINT sync, UINT flags) {
    static bool init = false;
    if (!init && g_cq) {
        sc->GetDevice(IID_PPV_ARGS(&g_dev));
        DXGI_SWAP_CHAIN_DESC desc; sc->GetDesc(&desc);
        g_frameCount = desc.BufferCount;

        D3D12_DESCRIPTOR_HEAP_DESC rtvD{ D3D12_DESCRIPTOR_HEAP_TYPE_RTV, g_frameCount, D3D12_DESCRIPTOR_HEAP_FLAG_NONE, 0 };
        g_dev->CreateDescriptorHeap(&rtvD, IID_PPV_ARGS(&g_rtvHeap));
        D3D12_DESCRIPTOR_HEAP_DESC srvD{ D3D12_DESCRIPTOR_HEAP_TYPE_CBV_SRV_UAV, 1, D3D12_DESCRIPTOR_HEAP_FLAG_SHADER_VISIBLE, 0 };
        g_dev->CreateDescriptorHeap(&srvD, IID_PPV_ARGS(&g_srvHeap));

        UINT rtvInc = g_dev->GetDescriptorHandleIncrementSize(D3D12_DESCRIPTOR_HEAP_TYPE_RTV);
        auto h = g_rtvHeap->GetCPUDescriptorHandleForHeapStart();
        for (UINT i = 0; i < g_frameCount; ++i) {
            sc->GetBuffer(i, IID_PPV_ARGS(&g_frames[i].rt));
            g_dev->CreateRenderTargetView(g_frames[i].rt, nullptr, h);
            g_frames[i].rtvHandle = h;
            g_dev->CreateCommandAllocator(D3D12_COMMAND_LIST_TYPE_DIRECT, IID_PPV_ARGS(&g_frames[i].alloc));
            h.ptr += rtvInc;
        }

        ImGui::CreateContext();
        ImGui_ImplWin32_Init(desc.OutputWindow);
        ImGui_ImplDX12_Init(g_dev, g_frameCount, DXGI_FORMAT_R8G8B8A8_UNORM, g_srvHeap,
                            g_srvHeap->GetCPUDescriptorHandleForHeapStart(),
                            g_srvHeap->GetGPUDescriptorHandleForHeapStart());
        init = true;
    }
    if (init) {
        ImGui_ImplDX12_NewFrame(); ImGui_ImplWin32_NewFrame(); ImGui::NewFrame();
        // draw
        ImGui::Render();
        UINT idx = sc->GetCurrentBackBufferIndex();
        auto& f = g_frames[idx];
        f.alloc->Reset();
        ID3D12GraphicsCommandList* cmd = nullptr;
        g_dev->CreateCommandList(0, D3D12_COMMAND_LIST_TYPE_DIRECT, f.alloc, nullptr, IID_PPV_ARGS(&cmd));
        D3D12_RESOURCE_BARRIER b{};
        b.Transition.pResource = f.rt;
        b.Transition.StateBefore = D3D12_RESOURCE_STATE_PRESENT;
        b.Transition.StateAfter  = D3D12_RESOURCE_STATE_RENDER_TARGET;
        cmd->ResourceBarrier(1, &b);
        cmd->OMSetRenderTargets(1, &f.rtvHandle, FALSE, nullptr);
        cmd->SetDescriptorHeaps(1, &g_srvHeap);
        ImGui_ImplDX12_RenderDrawData(ImGui::GetDrawData(), cmd);
        std::swap(b.Transition.StateBefore, b.Transition.StateAfter);
        cmd->ResourceBarrier(1, &b);
        cmd->Close();
        g_cq->ExecuteCommandLists(1, reinterpret_cast<ID3D12CommandList**>(&cmd));
        cmd->Release();
    }
    return oPresent(sc, sync, flags);
}
```

Build: `cl /std:c++20 /O2 /LD dllmain.cpp /link d3d12.lib dxgi.lib`. First failure point: `g_cq` reste null parce que ExecuteCommandLists n'est jamais hooked assez tôt  -  hook les deux au démarrage via dummy device + swapchain.

## Vulkan  -  VR titles, some modern engines

Hook point: `vkQueuePresentKHR`. Loader injection via `VK_LAYER_PATH` env or implicit layer manifest.

```cpp
#include <vulkan/vulkan.h>

static PFN_vkQueuePresentKHR oQueuePresent = nullptr;

VkResult VKAPI_CALL hkQueuePresent(VkQueue q, const VkPresentInfoKHR* info) {
    // ImGui_ImplVulkan_NewFrame / record command buffer against swapchain image
    // ...
    return oQueuePresent(q, info);
}
```

Simplest injection: ship a Vulkan layer DLL + a manifest `.json` and set `VK_INSTANCE_LAYERS` or drop the manifest in `HKLM\SOFTWARE\Khronos\Vulkan\ImplicitLayers`.

Build: layer DLL, loader picks it up automatically. First failure point: certains runtimes désactivent implicit layers via `VK_LOADER_DISABLE_IMPLICIT_LAYERS=1`  -  fallback sur hook de `GetDeviceProcAddr`.

## OpenGL  -  Minecraft Java, older titles

Hook point: `wglSwapBuffers` (exported by `opengl32.dll`).

```cpp
#include <windows.h>
#include <gl/GL.h>
#pragma comment(lib, "opengl32.lib")

typedef BOOL (WINAPI* SwapBuffers_t)(HDC);
static SwapBuffers_t oSwap = nullptr;

BOOL WINAPI hkSwapBuffers(HDC hdc) {
    static bool init = false;
    if (!init) {
        HWND hwnd = WindowFromDC(hdc);
        ImGui::CreateContext();
        ImGui_ImplWin32_Init(hwnd);
        ImGui_ImplOpenGL3_Init("#version 130");
        init = true;
    }
    ImGui_ImplOpenGL3_NewFrame(); ImGui_ImplWin32_NewFrame(); ImGui::NewFrame();
    // draw
    ImGui::Render();
    ImGui_ImplOpenGL3_RenderDrawData(ImGui::GetDrawData());
    return oSwap(hdc);
}
```

Build: `cl /std:c++20 /O2 /LD dllmain.cpp /link opengl32.lib user32.lib gdi32.lib`. First failure point: Minecraft lance une JVM dont l'OpenGL context vit dans un thread différent  -  faire tourner ImGui depuis le même thread que le GL context ou utiliser `wglMakeCurrent` autour du draw.
