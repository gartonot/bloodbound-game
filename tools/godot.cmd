@echo off
setlocal
if not defined GODOT_BIN set "GODOT_BIN=D:\Godot\Godot_v4.8-stable_win64_console.exe"
"%GODOT_BIN%" --path "%~dp0.." %*
