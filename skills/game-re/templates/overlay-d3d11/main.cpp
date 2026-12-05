#include <Windows.h>
#include <d3d11.h>
#include <dxgi.h>
#pragma comment(lib, "d3d11.lib")
#pragma comment(lib, "dxgi.lib")

static ID3D11Device*           g_pDevice   = nullptr;
static ID3D11DeviceContext*    g_pContext  = nullptr;
static IDXGISwapChain*         g_pSwap     = nullptr;
static ID3D11RenderTargetView* g_pRTV      = nullptr;

static void CreateRTV() {
    ID3D11Texture2D* bb = nullptr;
    g_pSwap->GetBuffer(0, __uuidof(ID3D11Texture2D), reinterpret_cast<void**>(&bb));
    g_pDevice->CreateRenderTargetView(bb, nullptr, &g_pRTV);
    bb->Release();
}

static void ReleaseRTV() {
    if (g_pRTV) { g_pRTV->Release(); g_pRTV = nullptr; }
}

static LRESULT CALLBACK WndProc(HWND hwnd, UINT msg, WPARAM wp, LPARAM lp) {
    if (msg == WM_SIZE && g_pSwap) {
        ReleaseRTV();
        g_pSwap->ResizeBuffers(0, 0, 0, DXGI_FORMAT_UNKNOWN, 0);
        CreateRTV();
        return 0;
    }
    if (msg == WM_DESTROY) { PostQuitMessage(0); return 0; }
    return DefWindowProcW(hwnd, msg, wp, lp);
}

int WINAPI wWinMain(HINSTANCE hInst, HINSTANCE, LPWSTR, int) {
    WNDCLASSEXW wc{ sizeof(wc) };
    wc.lpfnWndProc   = WndProc;
    wc.hInstance     = hInst;
    wc.lpszClassName = L"shim_overlay";
    RegisterClassExW(&wc);
    int W = GetSystemMetrics(SM_CXSCREEN), H = GetSystemMetrics(SM_CYSCREEN);
    HWND hwnd = CreateWindowExW(WS_EX_TOPMOST | WS_EX_LAYERED | WS_EX_TRANSPARENT,
                                wc.lpszClassName, L"", WS_POPUP, 0, 0, W, H,
                                nullptr, nullptr, hInst, nullptr);
    SetLayeredWindowAttributes(hwnd, RGB(0, 0, 0), 0, LWA_COLORKEY);

    DXGI_SWAP_CHAIN_DESC scd{};
    scd.BufferCount       = 2;
    scd.BufferDesc.Format = DXGI_FORMAT_R8G8B8A8_UNORM;
    scd.BufferUsage       = DXGI_USAGE_RENDER_TARGET_OUTPUT;
    scd.OutputWindow      = hwnd;
    scd.SampleDesc.Count  = 1;
    scd.Windowed          = TRUE;
    scd.SwapEffect        = DXGI_SWAP_EFFECT_FLIP_DISCARD;

    D3D_FEATURE_LEVEL fl;
    D3D11CreateDeviceAndSwapChain(nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, 0,
                                  nullptr, 0, D3D11_SDK_VERSION, &scd,
                                  &g_pSwap, &g_pDevice, &fl, &g_pContext);
    CreateRTV();
    ShowWindow(hwnd, SW_SHOW);

    MSG msg; float clr[4] = { 0.f, 0.f, 0.f, 0.f };
    while (true) {
        while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) {
            if (msg.message == WM_QUIT) return 0;
            TranslateMessage(&msg); DispatchMessageW(&msg);
        }
        g_pContext->OMSetRenderTargets(1, &g_pRTV, nullptr);
        g_pContext->ClearRenderTargetView(g_pRTV, clr);
        g_pSwap->Present(1, 0);
    }
}
