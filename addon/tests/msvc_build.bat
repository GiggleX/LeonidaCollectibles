@echo off
rem msvc_build.bat <VISE source> <out folder>: the add-on and those of its tests that run without a mouse with Visual Studio, for trying things out. The released file comes from build.sh.
for /f "delims=" %%v in ('dir /b /ad "%ProgramFiles%\Microsoft Visual Studio"') do for %%e in (Community Professional Enterprise BuildTools) do if exist "%ProgramFiles%\Microsoft Visual Studio\%%v\%%e\VC\Auxiliary\Build\vcvars64.bat" set VC=%ProgramFiles%\Microsoft Visual Studio\%%v\%%e\VC\Auxiliary\Build\vcvars64.bat
call "%VC%" >nul 2>&1
cd /d "%~dp0"
set F=/nologo /std:c++20 /O2 /MT /W3 /wd4996 /DWIN32_LEAN_AND_MEAN /DNOMINMAX /D_WIN32_WINNT=0x0A00 /I"%~1\sdk\include" /I"%~1\core\include"
ml64 /nologo /c /Fo"%~2\msvc.obj" msvc.asm >nul || exit /b 1
ml64 /nologo /c /Fo"%~2\msvc_safe.obj" msvc_safe.asm >nul || exit /b 1
rc /nologo /fo "%~2\version.res" ..\src\version.rc || exit /b 1
cl %F% /EHsc /GR- /LD /Fo"%~2\\" /Fe"%~2\leonida_collectibles_addon.asi" ..\src\main.cpp "%~2\msvc.obj" "%~2\msvc_safe.obj" "%~2\version.res" /link /Brepro user32.lib gdi32.lib ole32.lib uuid.lib winhttp.lib advapi32.lib || exit /b 1
cl %F% /EHsc /UWIN32_LEAN_AND_MEAN /Fo"%~2\\" /Fe"%~2\markers_test.exe" markers_test.cpp "%~2\msvc.obj" "%~2\msvc_safe.obj" user32.lib || exit /b 1
cl %F% /EHsc /LD /Fo"%~2\\" /Fe"%~2\vise_core.dll" fake_core.cpp || exit /b 1
cl %F% /EHsc /Fo"%~2\\" /Fe"%~2\zoom_test.exe" zoom_test.cpp || exit /b 1
cl %F% /EHsc /UWIN32_LEAN_AND_MEAN /Fo"%~2\\" /Fe"%~2\pictures_test.exe" pictures_test.cpp || exit /b 1
cl %F% /EHsc /Fo"%~2\\" /Fe"%~2\raw_test.exe" raw_test.cpp user32.lib || exit /b 1
cl %F% /EHsc /Fo"%~2\\" /Fe"%~2\safe_test.exe" safe_test.cpp "%~2\msvc_safe.obj" user32.lib || exit /b 1
