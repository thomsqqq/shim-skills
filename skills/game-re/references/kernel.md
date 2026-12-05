<!-- requires: none -->
<!-- unlocks: kernel-side memory access, syscall filtering -->
# kernel

## KMDF skeleton (minimal)

```cpp
#include <ntddk.h>
#include <wdm.h>

DRIVER_UNLOAD DriverUnload;
void DriverUnload(PDRIVER_OBJECT drv) { UNREFERENCED_PARAMETER(drv); }

extern "C" NTSTATUS DriverEntry(PDRIVER_OBJECT drv, PUNICODE_STRING reg) {
    UNREFERENCED_PARAMETER(reg);
    drv->DriverUnload = DriverUnload;
    // set IRP_MJ_* dispatch routines, create device, create symlink
    return STATUS_SUCCESS;
}
```

Build: WDK + EWDK, `msbuild /p:Configuration=Release /p:Platform=x64`. Signing required for Test Mode.

## IOCTL contract

One IOCTL per operation. Define codes with `CTL_CODE`:

```cpp
#define IOCTL_READ_MEM CTL_CODE(FILE_DEVICE_UNKNOWN, 0x800, METHOD_BUFFERED, FILE_ANY_ACCESS)

struct ReadMemRequest { ULONG64 pid; ULONG64 address; ULONG64 size; };
// output buffer receives the bytes
```

UM side: `DeviceIoControl(hDev, IOCTL_READ_MEM, &req, sizeof(req), outBuf, outSize, &ret, nullptr)`.

## ObRegisterCallbacks

```cpp
OB_CALLBACK_REGISTRATION reg{};
OB_OPERATION_REGISTRATION op{};
op.ObjectType           = PsProcessType;
op.Operations           = OB_OPERATION_HANDLE_CREATE | OB_OPERATION_HANDLE_DUPLICATE;
op.PreOperation         = ObPreCallback;
op.PostOperation        = nullptr;
reg.Version             = OB_FLT_REGISTRATION_VERSION;
reg.OperationRegistrationCount = 1;
RtlInitUnicodeString(&reg.Altitude, L"321000");
reg.OperationRegistration = &op;
PVOID handle = nullptr;
ObRegisterCallbacks(&reg, &handle);
```

Pre-callback signature:
```cpp
OB_PREOP_CALLBACK_STATUS ObPreCallback(PVOID ctx, POB_PRE_OPERATION_INFORMATION info) {
    if (info->KernelHandle) return OB_PREOP_SUCCESS;
    info->Parameters->CreateHandleInformation.DesiredAccess &=
        ~(PROCESS_VM_READ | PROCESS_VM_WRITE | PROCESS_VM_OPERATION | PROCESS_CREATE_THREAD);
    return OB_PREOP_SUCCESS;
}
```

## Altitude

Altitude is a string that determines callback ordering on the same object type.
Higher altitude = called first. Use a unique value from your KMDF INF or the Microsoft altitude registry.
Two drivers with the same altitude on the same type: load order decides.
