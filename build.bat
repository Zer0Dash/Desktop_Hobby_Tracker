@echo off
setlocal enabledelayedexpansion

REM ================================================================
REM  Hobby Tracker - portable build script (no hardcoded paths)
REM
REM  Settings are read from config.ini (section [build]) and from
REM  the optional, git-ignored config.ini.local which overrides it.
REM  Empty values trigger auto-detection of Qt, MinGW, CMake, Ninja.
REM
REM  Command line overrides:
REM    build.bat /p:QT_DIR=C:\Qt\6.9.0\mingw_64
REM    build.bat /p:TYPES=Release
REM ================================================================

set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"
set "DIST_DIR=%ROOT%\build\HobbyTracker_Desktop"
set "CONFIG_FILE=%ROOT%\config.ini"
set "LOCAL_CONFIG=%ROOT%\config.ini.local"

REM --- Defaults (overridden by config.ini, config.ini.local and CLI) ---
set "QT_DIR="
set "QT_ROOT_DIR="
set "MINGW_DIR="
set "CMAKE_EXE="
set "NINJA_EXE="
set "TYPES=Debug Release"

call :read_config "%CONFIG_FILE%"
if exist "%LOCAL_CONFIG%" call :read_config "%LOCAL_CONFIG%"

REM --- Command line overrides ---
:parse_args
if "%~1"=="" goto :args_done
set "ARG=%~1"
set "ARG=%ARG:/p=%"
for /f "tokens=1,* delims==" %%a in ("%ARG%") do (
    if /i "%%a"=="QT_DIR"      set "QT_DIR=%%b"
    if /i "%%a"=="QT_ROOT_DIR" set "QT_ROOT_DIR=%%b"
    if /i "%%a"=="MINGW_DIR"   set "MINGW_DIR=%%b"
    if /i "%%a"=="CMAKE_EXE"   set "CMAKE_EXE=%%b"
    if /i "%%a"=="NINJA_EXE"   set "NINJA_EXE=%%b"
    if /i "%%a"=="TYPES"       set "TYPES=%%b"
)
shift
goto :parse_args
:args_done

call :detect_qt
if errorlevel 1 exit /b 1
call :detect_qt_root
call :detect_mingw
if errorlevel 1 exit /b 1
call :detect_cmake
if errorlevel 1 exit /b 1
call :detect_ninja
if errorlevel 1 exit /b 1

set "PATH=%MINGW_DIR%\bin;%QT_DIR%\bin;%PATH%"

echo.
echo Config:     %CONFIG_FILE%
if exist "%LOCAL_CONFIG%" echo Overrides:  %LOCAL_CONFIG%
echo Qt:         %QT_DIR%
echo MinGW:      %MINGW_DIR%
echo CMake:      %CMAKE_EXE%
echo Ninja:      %NINJA_EXE%
echo Types:      %TYPES%
echo.

set "BUILT_RELEASE="
for %%T in (%TYPES%) do (
    call :build_type %%T
    if errorlevel 1 exit /b 1
    if /i "%%T"=="Release" set "BUILT_RELEASE=1"
)

echo.
echo === Deploy standalone app to %DIST_DIR% ===
if exist "%DIST_DIR%" rmdir /s /q "%DIST_DIR%"
if errorlevel 1 (
    echo ERROR: cannot clean %DIST_DIR%. Close the running app and try again.
    exit /b 1
)
mkdir "%DIST_DIR%"

set "DEPLOY_SRC="
set "DEPLOY_FLAGS=--release"
if defined BUILT_RELEASE (
    set "DEPLOY_SRC=%ROOT%\build\Release\Gui_Hobby_Tracker.exe"
) else (
    set "DEPLOY_SRC=%ROOT%\build\Debug\Gui_Hobby_Tracker.exe"
    set "DEPLOY_FLAGS=--debug"
)
if not exist "!DEPLOY_SRC!" (
    echo ERROR: !DEPLOY_SRC! not found.
    exit /b 1
)
copy /y "!DEPLOY_SRC!" "%DIST_DIR%\" >nul
if errorlevel 1 exit /b 1

"%QT_DIR%\bin\windeployqt.exe" !DEPLOY_FLAGS! --no-translations "%DIST_DIR%\Gui_Hobby_Tracker.exe"
if errorlevel 1 exit /b 1

REM Ship the runtime config next to the executable
copy /y "%CONFIG_FILE%" "%DIST_DIR%\" >nul
if exist "%LOCAL_CONFIG%" copy /y "%LOCAL_CONFIG%" "%DIST_DIR%\" >nul

echo.
echo Done! Standalone app: %DIST_DIR%\Gui_Hobby_Tracker.exe
for %%T in (%TYPES%) do echo Build %%T: %ROOT%\build\%%T\Gui_Hobby_Tracker.exe
exit /b 0


REM ================================================================
REM  Subroutines
REM ================================================================

:read_config
if not exist "%~1" exit /b 0
for /f "usebackq tokens=1,* delims==" %%a in ("%~1") do (
    set "KEY=%%a"
    set "VAL=%%b"
    REM strip comments and surrounding spaces
    for /f "tokens=* delims= " %%v in ("!VAL!") do set "VAL=%%v"
    set "KEY=!KEY: =!"
    if /i "!KEY!"=="QT_ROOT_DIR" if not "!VAL!"=="" set "QT_ROOT_DIR=!VAL!"
    if /i "!KEY!"=="QT_DIR"      if not "!VAL!"=="" set "QT_DIR=!VAL!"
    if /i "!KEY!"=="MINGW_DIR"   if not "!VAL!"=="" set "MINGW_DIR=!VAL!"
    if /i "!KEY!"=="CMAKE_EXE"   if not "!VAL!"=="" set "CMAKE_EXE=!VAL!"
    if /i "!KEY!"=="NINJA_EXE"   if not "!VAL!"=="" set "NINJA_EXE=!VAL!"
    if /i "!KEY!"=="TYPES"       if not "!VAL!"=="" set "TYPES=!VAL!"
)
exit /b 0

:build_type
set "TYPE=%~1"
echo === Configure %TYPE% ===
"%CMAKE_EXE%" -S "%ROOT%" -B "%ROOT%\build\%TYPE%" -G Ninja ^
    -DCMAKE_BUILD_TYPE=%TYPE% ^
    -DCMAKE_PREFIX_PATH="%QT_DIR%" ^
    -DCMAKE_CXX_COMPILER="%MINGW_DIR%\bin\g++.exe" ^
    -DCMAKE_MAKE_PROGRAM="%NINJA_EXE%"
if errorlevel 1 exit /b 1
echo === Build %TYPE% ===
"%CMAKE_EXE%" --build "%ROOT%\build\%TYPE%"
if errorlevel 1 exit /b 1
exit /b 0

:detect_qt
if defined QT_DIR goto :check_qt_dir
goto :search_qt
:check_qt_dir
for %%i in ("%QT_DIR%") do set "QT_DIR=%%~fi"
if exist "%QT_DIR%\bin\windeployqt.exe" exit /b 0
echo ERROR: QT_DIR is set, but "%QT_DIR%\bin\windeployqt.exe" was not found.
exit /b 1

:search_qt
REM 1) qmake or windeployqt already in PATH
for /f "delims=" %%i in ('where qmake.exe 2^>nul') do (
    for %%j in ("%%~dpi..") do set "QT_DIR=%%~fj"
    if exist "!QT_DIR!\bin\windeployqt.exe" exit /b 0
)
for /f "delims=" %%i in ('where windeployqt.exe 2^>nul') do (
    for %%j in ("%%~dpi..") do set "QT_DIR=%%~fj"
    if exist "!QT_DIR!\bin\windeployqt.exe" exit /b 0
)
REM 2) search standard Qt installation roots
set "PF86=%ProgramFiles(x86)%"
for %%r in (
    "!QT_ROOT_DIR!"
    "!USERPROFILE!\Qt"
    "C:\Qt"
    "D:\Qt"
    "E:\Qt"
    "!ProgramFiles!\Qt"
    "!PF86!\Qt"
    "!LOCALAPPDATA!\Programs\Qt"
) do (
    if not "%%~r"=="" if exist "%%~r" (
        for /f "delims=" %%v in ('dir /b /ad /o-n "%%~r\6.*" 2^>nul') do (
            if exist "%%~r\%%v\mingw_64\bin\windeployqt.exe" (
                for %%j in ("%%~r\%%v\mingw_64") do set "QT_DIR=%%~fj"
                exit /b 0
            )
        )
    )
)
echo ERROR: Qt not found.
echo   Set QT_ROOT_DIR or QT_DIR in the [build] section of config.ini
echo   (or in the git-ignored config.ini.local).
exit /b 1

:detect_qt_root
set "_cur=%QT_DIR%"
set "QT_ROOT="
for /l %%i in (1,1,5) do (
    if not defined QT_ROOT (
        for %%j in ("!_cur!") do set "_cur=%%~fj"
        if exist "!_cur!\Tools" set "QT_ROOT=!_cur!"
        for %%j in ("!_cur!\..") do set "_cur=%%~fj"
    )
)
if not defined QT_ROOT set "QT_ROOT=%QT_DIR%"
exit /b 0

:detect_mingw
if defined MINGW_DIR goto :check_mingw_dir
goto :search_mingw
:check_mingw_dir
for %%i in ("%MINGW_DIR%") do set "MINGW_DIR=%%~fi"
if exist "%MINGW_DIR%\bin\g++.exe" exit /b 0
echo ERROR: MINGW_DIR is set, but "%MINGW_DIR%\bin\g++.exe" was not found.
exit /b 1

:search_mingw
REM 1) MinGW shipped with Qt
for /f "delims=" %%m in ('dir /b /ad /o-n "!QT_ROOT!\Tools\mingw*_64" 2^>nul') do (
    if exist "!QT_ROOT!\Tools\%%m\bin\g++.exe" (
        set "MINGW_DIR=!QT_ROOT!\Tools\%%m"
        exit /b 0
    )
)
REM 2) g++ available in PATH
for /f "delims=" %%g in ('where g++.exe 2^>nul') do (
    for %%i in ("%%~dpg..") do set "MINGW_DIR=%%~fi"
    if exist "!MINGW_DIR!\bin\g++.exe" exit /b 0
)
echo ERROR: MinGW compiler not found.
echo   Set MINGW_DIR in the [build] section of config.ini
echo   (or in the git-ignored config.ini.local).
exit /b 1

:detect_cmake
if defined CMAKE_EXE goto :check_cmake
for /f "delims=" %%c in ('where cmake.exe 2^>nul') do (
    set "CMAKE_EXE=%%c"
    exit /b 0
)
if exist "!QT_ROOT!\Tools\CMake_64\bin\cmake.exe" (
    set "CMAKE_EXE=!QT_ROOT!\Tools\CMake_64\bin\cmake.exe"
    exit /b 0
)
echo ERROR: cmake not found.
echo   Install CMake and add it to PATH, or set CMAKE_EXE in config.ini.
exit /b 1
:check_cmake
for %%i in ("%CMAKE_EXE%") do set "CMAKE_EXE=%%~fi"
if exist "%CMAKE_EXE%" exit /b 0
echo ERROR: CMAKE_EXE is set, but "%CMAKE_EXE%" was not found.
exit /b 1

:detect_ninja
if defined NINJA_EXE goto :check_ninja
for /f "delims=" %%n in ('where ninja.exe 2^>nul') do (
    set "NINJA_EXE=%%n"
    exit /b 0
)
if exist "!QT_ROOT!\Tools\Ninja\ninja.exe" (
    set "NINJA_EXE=!QT_ROOT!\Tools\Ninja\ninja.exe"
    exit /b 0
)
echo ERROR: ninja not found.
echo   Install Ninja and add it to PATH, or set NINJA_EXE in config.ini.
exit /b 1
:check_ninja
for %%i in ("%NINJA_EXE%") do set "NINJA_EXE=%%~fi"
if exist "%NINJA_EXE%" exit /b 0
echo ERROR: NINJA_EXE is set, but "%NINJA_EXE%" was not found.
exit /b 1