@echo off
cl /std:c++20 /O2 /EHsc /nologo main.cpp /link /SUBSYSTEM:WINDOWS /OUT:overlay.exe
