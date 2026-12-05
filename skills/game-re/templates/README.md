# templates

Scaffolds the `game-re` skill clones into the cwd on `/game-re scaffold <name>`.

| Name | Description | Build |
|---|---|---|
| `external-reader` | Usermode RPM shell: pid-by-name, mod-base, templated `rd<T>`. | `build.bat` (MSVC) or `cmake . && cmake --build .` |
| `overlay-d3d11`   | Topmost layered WS_EX_TRANSPARENT window, D3D11 swapchain + resize path. | `build.bat` (MSVC) |
| `kmdf-driver`     | Minimal kernel driver with one `IOCTL_READ_MEM` (METHOD_BUFFERED). | EWDK + `msbuild` |

Copy a folder, rename, compile. Nothing in these files refuses to build  -  the only `// FILL:`
items live inline where offsets or ids are environment-specific.
