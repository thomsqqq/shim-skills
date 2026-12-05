<!-- requires: none -->
<!-- unlocks: engines.md, overlay.md, integrity.md -->
# primitives

## RPM/WPM wrappers

```cpp
template<typename T>
T rd(HANDLE h, uintptr_t a) {
    T v{};
    SIZE_T n;
    ReadProcessMemory(h, reinterpret_cast<LPCVOID>(a), &v, sizeof(T), &n);
    return v;
}

template<typename T>
bool wr(HANDLE h, uintptr_t a, const T& v) {
    SIZE_T n;
    return WriteProcessMemory(h, reinterpret_cast<LPVOID>(a), &v, sizeof(T), &n) && n == sizeof(T);
}
```

## Handle hygiene

- `OpenProcess` with minimum required access; never `PROCESS_ALL_ACCESS` in production.
- Always `CloseHandle` on error paths. RAII wrapper:

```cpp
struct ProcHandle {
    HANDLE h = INVALID_HANDLE_VALUE;
    ~ProcHandle() { if (h != INVALID_HANDLE_VALUE) CloseHandle(h); }
    operator HANDLE() const { return h; }
};
```

## Kernel memory copy (from driver)

```cpp
// MmCopyMemory with MM_COPY_MEMORY_VIRTUAL; avoids faults on unmapped pages.
MM_COPY_ADDRESS src{};
src.VirtualAddress = reinterpret_cast<PVOID>(targetVa);
SIZE_T copied = 0;
NTSTATUS st = MmCopyMemory(dst, src, size, MM_COPY_MEMORY_VIRTUAL, &copied);
```

## PID by name

```cpp
DWORD pid_by_name(const wchar_t* name) {
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    PROCESSENTRY32W pe{ sizeof(pe) };
    for (BOOL ok = Process32FirstW(snap, &pe); ok; ok = Process32NextW(snap, &pe))
        if (!_wcsicmp(pe.szExeFile, name)) { CloseHandle(snap); return pe.th32ProcessID; }
    CloseHandle(snap);
    return 0;
}
```

## Module base by name

```cpp
uintptr_t mod_base(DWORD pid, const wchar_t* dll) {
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPMODULE | TH32CS_SNAPMODULE32, pid);
    MODULEENTRY32W me{ sizeof(me) };
    for (BOOL ok = Module32FirstW(snap, &me); ok; ok = Module32NextW(snap, &me))
        if (!_wcsicmp(me.szModule, dll)) { CloseHandle(snap); return (uintptr_t)me.modBaseAddr; }
    CloseHandle(snap);
    return 0;
}
```
