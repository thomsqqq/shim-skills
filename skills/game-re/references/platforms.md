<!-- requires: none -->
<!-- unlocks: targets outside Windows x64 PC -->
# platforms

## Linux

External read with `process_vm_readv` (no attach needed if `ptrace_scope=0` and same UID):
```cpp
#include <sys/uio.h>
ssize_t rd(pid_t pid, uintptr_t addr, void* buf, size_t n) {
    iovec local{ buf, n }, remote{ (void*)addr, n };
    return process_vm_readv(pid, &local, 1, &remote, 1, 0);
}
```
Module base: parse `/proc/<pid>/maps` for the game binary path, take the first r-xp line's start.

Injection: `ptrace(PTRACE_ATTACH)`, write `dlopen("./cheat.so", RTLD_NOW)` call via `SetThreadContext`-equivalent (`PTRACE_SETREGS`), resume, detach.

## macOS

External:
```cpp
#include <mach/mach.h>
task_t t;
task_for_pid(mach_task_self(), pid, &t);   // needs entitlement or SIP off
mach_vm_size_t out;
mach_vm_read_overwrite(t, addr, size, (mach_vm_address_t)buf, &out);
```

Entitlement needed to codesign:
```xml
<key>com.apple.security.cs.debugger</key><true/>
<key>com.apple.security.cs.disable-library-validation</key><true/>
```
Sign: `codesign --entitlements ent.plist --force --sign - ./reader`.

Injection: `thread_create_running` after `task_for_pid`; or `DYLD_INSERT_LIBRARIES=/path/cheat.dylib ./Game.app/Contents/MacOS/Game` (SIP must allow it).

## iOS (jailbroken)

Frida is the primary tool. Example attach + hook:
```javascript
Interceptor.attach(Module.findExportByName('UnityFramework', 'il2cpp_init'), {
    onEnter(args) { send('il2cpp_init called'); }
});
```
Native: `task_for_pid` + `mach_vm_*` same as macOS, but needs AMFI patch (jailbreak).

Package as `.deb` for Cydia/Sileo; tweak via Theos:
```make
TARGET := iphone:clang:latest:14.0
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = cheat
cheat_FILES = Tweak.xm
include $(THEOS_MAKE_PATH)/tweak.mk
```

## Android

External on API 23+ without root via `process_vm_readv`:
```cpp
// Same as Linux; works on android-ndk cross-compile with -llog
```

With root: `/proc/<pid>/mem` directly, or `ptrace`. Injection: `ptrace` + `dlopen` from a native injector.

Modern: Frida gadget bundled into the APK, or Zygisk module (rooted Magisk).

Package: `.so` loaded by Frida, or injected via `am start` + ptrace from a native binary pushed via `adb push`.

## Nintendo Switch (Atmosphere CFW)

RAM dump + live cheats via `dmnt` (Atmosphere subsystem). Cheat format:
```
[Toggle infinite health]
08000000 02345678 00000063  ; write constant 0x63 at offset 0x02345678
```
Store under `/atmosphere/contents/<TID>/cheats/<BID>.txt`. Toggle via EdiZon-SE.

Custom sysmodules: C++ targeting libnx, build with devkitPro, drop in `/atmosphere/contents/<TID>/exefs/main`.

Memory layout: read `/dev/mem` equivalent via `svcReadDebugProcessMemory` after `svcDebugActiveProcess`.

## PS4 / PS5

Chain:
1. Entry via WebKit exploit on OS firmware ≤ exploitable version
2. Kernel exploit (e.g. `byepervisor`, `bad_hoist`) elevating to CR0.WP=0
3. Install HEN (Homebrew ENabler) + kernel patch for read/write via `kmem` device
4. ELF loader (`bin-loader`) streaming `.elf` over port 9020

Memory API post-exploit: `sceKernelVirtualQuery`, standard `mmap` + `mprotect`. Game-specific RE similar to x64 Linux (both are FreeBSD-based, LLVM toolchain).

## Xbox (Series X/S)

Dev mode available on retail unit: Xbox Live → Developer Mode activation. Gives UWP dev environment but no retail game memory access. Full RE requires devkit hardware (not consumer).

## Web / WASM

Dev tools in browser: `cheat engine for browser` (not practical), prefer modifying the WASM module directly:
```javascript
// Intercept WebAssembly.instantiate / instantiateStreaming, patch bytes before compile
const origInst = WebAssembly.instantiate;
WebAssembly.instantiate = async function(bytes, imports) {
    const view = new Uint8Array(bytes);
    // patch pattern in view
    return origInst(bytes, imports);
};
```
Delivered via a browser extension (`chrome.scripting.executeScript` at `document_start`) or Tampermonkey userscript.

## ARM64 Windows (Surface Pro 11, etc.)

Same Win32 API as x64 but ARM64 instruction set. `cl /arch:ARM64`. Hooks need ARM64 trampoline implementation (MinHook has a ARM64 fork).
