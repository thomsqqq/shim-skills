---
name: re-platforms
description: Non-Windows targets  -  Linux ptrace and process_vm_readv/writev for external memory access, macOS mach_vm_read/write and task_for_pid, iOS Frida / unc0ver chain, Android ptrace and /proc/<pid>/mem, Nintendo Switch RAM dump via Atmosphere, PS4/5 webkit chain outline. Load when the target isn't a Windows PC.
---

# re-platforms

Rules from shim-persona apply. See `skills/game-re/references/platforms.md`.

## Platform entry points

| Platform | External read | External write | Loader |
|---|---|---|---|
| Linux | `process_vm_readv` or `/proc/<pid>/mem` with `ptrace(PTRACE_ATTACH)` | `process_vm_writev` | LD_PRELOAD, dlopen injection via ptrace |
| macOS | `mach_vm_read_overwrite` after `task_for_pid` (needs entitlement or SIP off) | `mach_vm_write` | DYLD_INSERT_LIBRARIES, task_threads + thread_create_running |
| iOS (jailbroken) | Frida / `mach_vm_*` via `task_for_pid` | same | MobileSubstrate / Theos tweak |
| Android | `ptrace(PTRACE_ATTACH)` + `/proc/<pid>/mem`, or `process_vm_readv` (API 23+) | same | Frida, Xposed (root), Zygisk |
| Nintendo Switch | Atmosphere CFW + `dmnt` cheat engine | same | HBL, sysmodule via CFW |
| PS4/5 | Webkit → jailbreak → kernel R/W via `dlsym`+`setuid` chain | same | ELF loader post-exploit |

## Linux complete external reader

```cpp
#include <sys/uio.h>
#include <sys/types.h>
#include <sys/ptrace.h>
#include <unistd.h>
#include <fcntl.h>
#include <cstdint>
#include <cstdio>
#include <cstring>

ssize_t rd(pid_t pid, uintptr_t addr, void* buf, size_t len) {
    iovec local{ buf, len };
    iovec remote{ reinterpret_cast<void*>(addr), len };
    return process_vm_readv(pid, &local, 1, &remote, 1, 0);
}

int main(int argc, char** argv) {
    pid_t pid = std::atoi(argv[1]);
    uintptr_t addr = std::strtoull(argv[2], nullptr, 0);
    uint32_t v;
    if (rd(pid, addr, &v, sizeof(v)) != sizeof(v)) { perror("read"); return 1; }
    printf("0x%x\n", v);
}
```

Build: `g++ -O2 -std=c++20 reader.cpp -o reader`. First failure point: `/proc/sys/kernel/yama/ptrace_scope` = 1 (must be 0 or CAP_SYS_PTRACE).

## macOS

```cpp
#include <mach/mach.h>

task_t task;
if (task_for_pid(mach_task_self(), pid, &task) != KERN_SUCCESS) { /* needs entitlement + SIP off */ }
mach_vm_size_t out_size = 0;
mach_vm_read_overwrite(task, addr, len, (mach_vm_address_t)buf, &out_size);
```

Build: `clang++ -O2 -std=c++20 reader.cpp -o reader -framework CoreFoundation`. First failure point: unsigned binary refuses `task_for_pid` since Mojave without entitlement; sign with `com.apple.security.cs.debugger` or disable SIP (recovery mode: `csrutil disable`).

See `references/platforms.md` for Android, Switch, console chains.
