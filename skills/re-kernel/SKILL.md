---
name: re-kernel
description: Windows kernel drivers  -  KMDF skeleton, DriverEntry, device + symlink, single IOCTL contract (METHOD_BUFFERED CTL_CODE), ObRegisterCallbacks with altitude string, pre-op mask of PROCESS_VM_READ/WRITE/OPERATION/CREATE_THREAD/DUP_HANDLE. Load when the task names a driver, IOCTL, kernel callback, or MmCopyMemory.
---

# re-kernel

Rules from shim-persona apply. See `skills/game-re/references/kernel.md`.

## When to load

- "KMDF", "DriverEntry", "kernel driver"
- "IOCTL", "DeviceIoControl", "CTL_CODE"
- "ObRegisterCallbacks", "PsProcessType", "altitude"
- "MmCopyMemory", "kernel-side read"

## Produces

Driver `.c` with `DriverEntry`, `Unload`, device create + symlink; usermode caller with
`DeviceIoControl`; `ObPreCallback` that clears access bits on `OB_PRE_OPERATION_INFORMATION`.
Build line: WDK / EWDK, `msbuild /p:Configuration=Release /p:Platform=x64`.
