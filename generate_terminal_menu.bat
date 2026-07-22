@echo off
title TerminalMenu
set "SELF=%~dp0wt-context-menu.ps1"

if not exist "%SELF%" (
    echo [ERROR] Script not found: %SELF%
    pause
    exit /b 1
)

PowerShell -NoProfile -ExecutionPolicy Bypass -Command "& { . '%SELF%' -ShowMenu }"
