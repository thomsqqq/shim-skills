#include <ntddk.h>
#include <wdm.h>

#define DEVICE_NAME  L"\\Device\\shim_drv"
#define SYMLINK_NAME L"\\DosDevices\\shim_drv"
#define IOCTL_READ_MEM CTL_CODE(FILE_DEVICE_UNKNOWN, 0x800, METHOD_BUFFERED, FILE_ANY_ACCESS)

typedef struct _READ_REQ { ULONG64 Pid; ULONG64 Addr; ULONG64 Size; } READ_REQ, *PREAD_REQ;

static PDEVICE_OBJECT g_Dev = NULL;

static NTSTATUS CreateClose(PDEVICE_OBJECT dev, PIRP irp) {
    UNREFERENCED_PARAMETER(dev);
    irp->IoStatus.Status = STATUS_SUCCESS; irp->IoStatus.Information = 0;
    IoCompleteRequest(irp, IO_NO_INCREMENT);
    return STATUS_SUCCESS;
}

static NTSTATUS DeviceControl(PDEVICE_OBJECT dev, PIRP irp) {
    UNREFERENCED_PARAMETER(dev);
    PIO_STACK_LOCATION sl = IoGetCurrentIrpStackLocation(irp);
    NTSTATUS st = STATUS_INVALID_DEVICE_REQUEST;
    ULONG_PTR info = 0;

    if (sl->Parameters.DeviceIoControl.IoControlCode == IOCTL_READ_MEM) {
        if (sl->Parameters.DeviceIoControl.InputBufferLength >= sizeof(READ_REQ)) {
            PREAD_REQ req = (PREAD_REQ)irp->AssociatedIrp.SystemBuffer;
            if (sl->Parameters.DeviceIoControl.OutputBufferLength >= req->Size) {
                PEPROCESS target = NULL;
                st = PsLookupProcessByProcessId((HANDLE)req->Pid, &target);
                if (NT_SUCCESS(st)) {
                    KAPC_STATE apc; KeStackAttachProcess(target, &apc);
                    __try {
                        ProbeForRead((PVOID)req->Addr, (SIZE_T)req->Size, 1);
                        RtlCopyMemory(irp->AssociatedIrp.SystemBuffer, (PVOID)req->Addr, (SIZE_T)req->Size);
                        info = (ULONG_PTR)req->Size;
                    } __except (EXCEPTION_EXECUTE_HANDLER) { st = GetExceptionCode(); }
                    KeUnstackDetachProcess(&apc);
                    ObDereferenceObject(target);
                }
            }
        }
    }
    irp->IoStatus.Status = st; irp->IoStatus.Information = info;
    IoCompleteRequest(irp, IO_NO_INCREMENT);
    return st;
}

static void DriverUnload(PDRIVER_OBJECT drv) {
    UNICODE_STRING sym; RtlInitUnicodeString(&sym, SYMLINK_NAME);
    IoDeleteSymbolicLink(&sym);
    if (g_Dev) IoDeleteDevice(g_Dev);
    UNREFERENCED_PARAMETER(drv);
}

NTSTATUS DriverEntry(PDRIVER_OBJECT drv, PUNICODE_STRING reg) {
    UNREFERENCED_PARAMETER(reg);
    UNICODE_STRING dev, sym;
    RtlInitUnicodeString(&dev, DEVICE_NAME);
    RtlInitUnicodeString(&sym, SYMLINK_NAME);
    NTSTATUS st = IoCreateDevice(drv, 0, &dev, FILE_DEVICE_UNKNOWN, 0, FALSE, &g_Dev);
    if (!NT_SUCCESS(st)) return st;
    st = IoCreateSymbolicLink(&sym, &dev);
    if (!NT_SUCCESS(st)) { IoDeleteDevice(g_Dev); g_Dev = NULL; return st; }
    drv->DriverUnload                         = DriverUnload;
    drv->MajorFunction[IRP_MJ_CREATE]         = CreateClose;
    drv->MajorFunction[IRP_MJ_CLOSE]          = CreateClose;
    drv->MajorFunction[IRP_MJ_DEVICE_CONTROL] = DeviceControl;
    return STATUS_SUCCESS;
}
