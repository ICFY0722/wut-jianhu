@echo off
setlocal
title WUT Jianhu - Windows Forward+ R2
set "PYEXE=%LOCALAPPDATA%\Programs\Python\Python312\python.exe"
if exist "%PYEXE%" (
    "%PYEXE%" -I -B -X utf8 "%~dp0play.py" --rebuild
) else (
    where py.exe >nul 2>nul
    if errorlevel 1 (
        python.exe -I -B -X utf8 "%~dp0play.py" --rebuild
    ) else (
        py.exe -3 -I -B -X utf8 "%~dp0play.py" --rebuild
    )
)
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" (
    echo.
    echo Could not finish Jianhu. Check the message above. Code %RESULT%
    echo Requires 64-bit Python 3.12 or newer. Read START-HERE.txt.
    pause
)
exit /b %RESULT%
