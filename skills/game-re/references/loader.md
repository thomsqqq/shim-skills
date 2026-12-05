<!-- requires: primitives.md, kernel.md -->
<!-- unlocks: undetected injection, BYOVD chains -->
# loader

## Manual mapper  -  complete minimal implementation

```cpp
#include <Windows.h>
#include <cstdint>
#include <cstring>
#include <cstdio>
#include <vector>

// External manual map: load DLL bytes, allocate in target, resolve relocs + imports, call DllMain.

static std::vector<uint8_t> slurp(const char* path) {
    HANDLE f = CreateFileA(path, GENERIC_READ, FILE_SHARE_READ, nullptr, OPEN_EXISTING, 0, nullptr);
    DWORD sz = GetFileSize(f, nullptr);
    std::vector<uint8_t> buf(sz);
    DWORD rd; ReadFile(f, buf.data(), sz, &rd, nullptr);
    CloseHandle(f);
    return buf;
}

struct RemoteCtx {
    uintptr_t image;
    uintptr_t load;
    uintptr_t getProc;
};

// Shellcode-ish bootstrap executed in target to resolve imports + call DllMain.
// Keep it position-independent and small. Omitted here for brevity: see MemoryModule, Blackbone or
// Kernelm0d's manual mapper for reference. Below is the orchestration side.

bool manual_map(HANDLE hProc, const char* dllPath) {
    auto image = slurp(dllPath);
    auto dos = reinterpret_cast<IMAGE_DOS_HEADER*>(image.data());
    auto nt  = reinterpret_cast<IMAGE_NT_HEADERS64*>(image.data() + dos->e_lfanew);

    SIZE_T imgSize = nt->OptionalHeader.SizeOfImage;
    LPVOID remote = VirtualAllocEx(hProc, nullptr, imgSize, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE);
    if (!remote) return false;

    // Copy headers
    WriteProcessMemory(hProc, remote, image.data(), nt->OptionalHeader.SizeOfHeaders, nullptr);

    // Copy sections
    auto sec = IMAGE_FIRST_SECTION(nt);
    for (int i = 0; i < nt->FileHeader.NumberOfSections; ++i, ++sec) {
        if (!sec->SizeOfRawData) continue;
        WriteProcessMemory(hProc,
            reinterpret_cast<uint8_t*>(remote) + sec->VirtualAddress,
            image.data() + sec->PointerToRawData,
            sec->SizeOfRawData, nullptr);
    }

    // Apply relocations (delta = remote base - preferred base)
    uintptr_t delta = reinterpret_cast<uintptr_t>(remote) - nt->OptionalHeader.ImageBase;
    if (delta) {
        auto& relocDir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_BASERELOC];
        if (relocDir.Size) {
            auto reloc = reinterpret_cast<IMAGE_BASE_RELOCATION*>(image.data() +
                [&](){ auto s = IMAGE_FIRST_SECTION(nt); for (int i=0;i<nt->FileHeader.NumberOfSections;++i,++s)
                    if (relocDir.VirtualAddress >= s->VirtualAddress && relocDir.VirtualAddress < s->VirtualAddress + s->Misc.VirtualSize)
                        return s->PointerToRawData + (relocDir.VirtualAddress - s->VirtualAddress);
                return (DWORD)0; }());
            while (reloc->VirtualAddress) {
                DWORD count = (reloc->SizeOfBlock - sizeof(IMAGE_BASE_RELOCATION)) / sizeof(WORD);
                auto entries = reinterpret_cast<WORD*>(reloc + 1);
                for (DWORD k = 0; k < count; ++k) {
                    if ((entries[k] >> 12) == IMAGE_REL_BASED_DIR64) {
                        uintptr_t addr = reinterpret_cast<uintptr_t>(remote) + reloc->VirtualAddress + (entries[k] & 0xFFF);
                        uintptr_t v = 0;
                        ReadProcessMemory(hProc, reinterpret_cast<LPCVOID>(addr), &v, sizeof(v), nullptr);
                        v += delta;
                        WriteProcessMemory(hProc, reinterpret_cast<LPVOID>(addr), &v, sizeof(v), nullptr);
                    }
                }
                reloc = reinterpret_cast<IMAGE_BASE_RELOCATION*>(
                    reinterpret_cast<uint8_t*>(reloc) + reloc->SizeOfBlock);
            }
        }
    }

    // Resolve imports: inject a small stub that iterates import descriptors and calls
    // GetProcAddress/LoadLibraryA; or do it externally by walking the import table and writing
    // the resolved IAT entries via WriteProcessMemory using the target's own module list.

    // Call DllMain via CreateRemoteThread on (remote + entryPointRVA)
    DWORD entryRva = nt->OptionalHeader.AddressOfEntryPoint;
    auto entry = reinterpret_cast<LPTHREAD_START_ROUTINE>(
        reinterpret_cast<uint8_t*>(remote) + entryRva);
    HANDLE th = CreateRemoteThread(hProc, nullptr, 0, entry, remote, 0, nullptr);
    WaitForSingleObject(th, INFINITE);
    CloseHandle(th);

    // Wipe PE header
    DWORD old;
    VirtualProtectEx(hProc, remote, 0x1000, PAGE_READWRITE, &old);
    std::vector<uint8_t> zero(0x1000, 0);
    WriteProcessMemory(hProc, remote, zero.data(), 0x1000, nullptr);
    VirtualProtectEx(hProc, remote, 0x1000, old, &old);
    return true;
}
```

Build: `cl /std:c++20 /O2 mapper.cpp`. First failure point: imports non résolus  -  complete the stub, or resolve externally by walking `_IMAGE_IMPORT_DESCRIPTOR` + `GetModuleHandle` on the target's loaded modules.

## Thread start address spoofing

```cpp
// Avoid CreateRemoteThread's StartAddress pointing to your DLL. Instead:
// 1. CreateRemoteThread suspended, StartAddress = any legit function in a game module
// 2. GetThreadContext, patch Rip to actual DllMain, SetThreadContext
// 3. ResumeThread
CONTEXT ctx{}; ctx.ContextFlags = CONTEXT_FULL;
HANDLE th = CreateRemoteThread(hProc, nullptr, 0,
    (LPTHREAD_START_ROUTINE)(gameBase + 0x1234),  // legit function
    nullptr, CREATE_SUSPENDED, nullptr);
GetThreadContext(th, &ctx);
ctx.Rip = (DWORD64)realEntry;
ctx.Rcx = (DWORD64)dllBase;  // DllMain's hinstDLL
ctx.Rdx = DLL_PROCESS_ATTACH;
SetThreadContext(th, &ctx);
ResumeThread(th);
```

## BYOVD  -  vulnerable driver load

```cpp
// Install a known-signed vulnerable driver as a Windows service, start it.
SC_HANDLE scm = OpenSCManagerA(nullptr, nullptr, SC_MANAGER_ALL_ACCESS);
SC_HANDLE svc = CreateServiceA(scm, "rtcore", "rtcore",
    SERVICE_ALL_ACCESS, SERVICE_KERNEL_DRIVER, SERVICE_DEMAND_START, SERVICE_ERROR_NORMAL,
    "C:\\path\\RTCore64.sys", nullptr, nullptr, nullptr, nullptr, nullptr);
StartServiceA(svc, 0, nullptr);

HANDLE hDrv = CreateFileA("\\\\.\\RTCore64", GENERIC_READ | GENERIC_WRITE, 0, nullptr, OPEN_EXISTING, 0, nullptr);
// Now issue IOCTLs exposing arbitrary MSR R/W or phys memory R/W.
```

Build: `cl /std:c++20 /O2 byovd.cpp`. First failure point: Microsoft Vulnerable Driver Blocklist (Win11 22H2+) refuse le load → pick a driver not yet on the blocklist (list in `SiPolicy.p7b`, decode with `ciquery`), or exploit a fresh CVE.

Common BYOVD targets historically: `RTCore64.sys` (MSI Afterburner), `iqvw64e.sys` (Intel), `DBUtil_2_3.sys` (Dell), `gdrv.sys` (Gigabyte), `PhyMem.sys`, `atillk64.sys`. All blocklisted; rotation required.

## Kernel manual map (into kernel space)

Advanced: once you have arbitrary kernel write via BYOVD, map a full driver into kernel:

1. `MmAllocateContiguousMemorySpecifyCache` for driver image
2. Copy sections, apply relocs, resolve imports via `MmGetSystemRoutineAddress`
3. Build a fake `DRIVER_OBJECT`
4. Call `DriverEntry(driverObject, nullptr)` via your write primitive setting `KTHREAD->StartAddress`

See `kdmapper` (git) as reference implementation.
