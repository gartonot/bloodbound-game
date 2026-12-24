@echo off
if not exist "%~dp0.godot\imported\menu.png-*.ctex" (
    call "%~dp0tools\godot.cmd" --headless --import || exit /b 1
)
start "" "D:\Godot\Godot_v4.8-stable_win64.exe" --path "%~dp0."
