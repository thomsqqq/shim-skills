#include <Windows.h>
#include <TlHelp32.h>
#include <cstdint>
#include <cstdio>

struct ProcHandle {
    HANDLE h = INVALID_HANDLE_VALUE;
    ~ProcHandle() { if (h != INVALID_HANDLE_VALUE) CloseHandle(h); }
    operator HANDLE() const { return h; }
};

template<typename T>
T rd(HANDLE h, uintptr_t a) {
    T v{}; SIZE_T n;
    ReadProcessMemory(h, reinterpret_cast<LPCVOID>(a), &v, sizeof(T), &n);
    return v;
}

DWORD pid_by_name(const wchar_t* name) {
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    PROCESSENTRY32W pe{ sizeof(pe) };
    DWORD pid = 0;
    for (BOOL ok = Process32FirstW(snap, &pe); ok; ok = Process32NextW(snap, &pe))
        if (!_wcsicmp(pe.szExeFile, name)) { pid = pe.th32ProcessID; break; }
    CloseHandle(snap);
    return pid;
}

uintptr_t mod_base(DWORD pid, const wchar_t* dll) {
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPMODULE | TH32CS_SNAPMODULE32, pid);
    MODULEENTRY32W me{ sizeof(me) };
    uintptr_t base = 0;
    for (BOOL ok = Module32FirstW(snap, &me); ok; ok = Module32NextW(snap, &me))
        if (!_wcsicmp(me.szModule, dll)) { base = reinterpret_cast<uintptr_t>(me.modBaseAddr); break; }
    CloseHandle(snap);
    return base;
}

int wmain(int argc, wchar_t** argv) {
    const wchar_t* proc = argc > 1 ? argv[1] : L"notepad.exe";
    const wchar_t* dll  = argc > 2 ? argv[2] : L"notepad.exe";

    DWORD pid = pid_by_name(proc);
    if (!pid) { wprintf(L"not found: %ls\n", proc); return 1; }
    ProcHandle h; h.h = OpenProcess(PROCESS_VM_READ | PROCESS_QUERY_INFORMATION, FALSE, pid);
    if (h == nullptr) { wprintf(L"OpenProcess %lu\n", GetLastError()); return 1; }
    uintptr_t base = mod_base(pid, dll);
    wprintf(L"pid=%lu base=0x%zx  first_u32=0x%08x\n", pid, base, rd<uint32_t>(h, base));
    return 0;
}
