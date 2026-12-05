@echo off
rem Requires EWDK environment. Run from EWDK's LaunchBuildEnv.cmd.
msbuild /p:Configuration=Release /p:Platform=x64 shim_drv.vcxproj
