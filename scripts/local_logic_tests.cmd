@echo off
rem ThunderFighter local logic assertions (Windows): core gameplay rules + sound synthesis.
rem Covers auto-fire cadence, power/shield/bomb/life pickups, enemy roster, boss clear,
rem game-over & restart, seeded determinism, button hit-testing, bomb bullet clear,
rem drag bounds, and 16-bit PCM synthesis for every SoundEvent.
rem Runs in seconds before pushing - no macOS CI queue.
rem One-time deps:
rem   winget install Swift.Toolchain          (installs to %%LocalAppData%%\Programs\Swift)
rem   VS Build Tools 2022 + C++ workload      (swiftc linking needs MSVC env)
rem Usage: cmd /c scripts\local_logic_tests.cmd
setlocal
set "SWROOT=%LocalAppData%\Programs\Swift"
set "TC="
for /d %%D in ("%SWROOT%\Toolchains\*") do if not defined TC set "TC=%%D"
set "PLAT="
for /d %%D in ("%SWROOT%\Platforms\*") do if not defined PLAT set "PLAT=%%D"
set "RT="
for /d %%D in ("%SWROOT%\Runtimes\*") do if not defined RT set "RT=%%D"
if not defined TC echo [SKIP] Swift toolchain not found. Run: winget install Swift.Toolchain & exit /b 1
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
set "PATH=%TC%\usr\bin;%RT%\usr\bin;%PATH%"
set "SDKROOT=%PLAT%\Windows.platform\Developer\SDKs\Windows.sdk"
cd /d "%~dp0.."

echo == ThunderFighter game logic + sound synth assertions (local swiftc) ==
swiftc -O -o "%TEMP%\thunderfighter_logic_test.exe" scripts\game_logic_test.swift ThunderFighter\Core\GameCore.swift ThunderFighter\Core\SoundSynth.swift
if errorlevel 1 echo [FAIL] compile error & exit /b 1
"%TEMP%\thunderfighter_logic_test.exe"
if errorlevel 1 exit /b 1
echo [OK] all ThunderFighter logic tests passed
