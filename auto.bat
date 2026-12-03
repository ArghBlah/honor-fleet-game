@echo off
setlocal EnableExtensions EnableDelayedExpansion

rem Source is the folder containing this batch file.
set "SOURCE=%~dp0"
if "%SOURCE:~-1%"=="\" set "SOURCE=%SOURCE:~0,-1%"

rem Get the project folder name and its parent folder.
for %%I in ("%SOURCE%") do (
    set "PROJECT_NAME=%%~nxI"
    set "PARENT=%%~dpI"
)

rem Create the upload copy beside the original project.
set "DEST=%PARENT%%PROJECT_NAME%-upload"

echo.
echo Source:
echo   %SOURCE%
echo.
echo Destination:
echo   %DEST%
echo.

if exist "%DEST%" (
    echo Removing the previous upload copy...
    rmdir /s /q "%DEST%"

    if exist "%DEST%" (
        echo.
        echo ERROR: Windows could not remove:
        echo   %DEST%
        echo.
        echo Close File Explorer, Godot, and any program using that
        echo folder, then run this batch file again.
        pause
        exit /b 1
    )
)

mkdir "%DEST%"

if not exist "%DEST%" (
    echo.
    echo ERROR: Windows could not create:
    echo   %DEST%
    echo.
    echo Check your OneDrive permissions and available disk space.
    pause
    exit /b 1
)

echo Copying project files...

robocopy "%SOURCE%" "%DEST%" *.* /E /R:1 /W:1 /XJ ^
    /XD ".git" ".godot" ".import" ^
    /XF "*.import" "*.uid" "*.tmp" "*.log" "*.col.translation" ^
        "prepare_copilot_upload.bat"

set "RC=%ERRORLEVEL%"

echo.
echo Robocopy exit code: %RC%

rem Robocopy codes 0 through 7 mean success or success with differences.
if %RC% GEQ 8 (
    echo.
    echo ERROR: Robocopy failed with exit code %RC%.
    echo.
    echo Common causes:
    echo   8  - Some files could not be copied
    echo   16 - Invalid path or serious copy failure
    echo.
    echo Review the messages immediately above this error.
    pause
    exit /b %RC%
)

echo.
echo Adding .txt to Godot source and configuration files...

for %%E in (
    godot
    gd
    tscn
    tres
    res
    gdshader
    gdshaderinc
    cs
    csproj
    sln
    cfg
    ini
    shader
    compute
) do (
    for /r "%DEST%" %%F in (*.%%E) do (
        if exist "%%F" ren "%%F" "%%~nxF.txt"
    )
)

echo.
echo Building a file inventory...

(
    echo Project: %PROJECT_NAME%
    echo.
    for /r "%DEST%" %%F in (*) do (
        set "ITEM=%%F"
        echo !ITEM:%DEST%\=!
    )
) > "%DEST%\project_structure.txt"

echo.
echo ============================================================
echo Upload copy created successfully:
echo.
echo   %DEST%
echo.
echo Original project files were not changed.
echo ============================================================
echo.

start "" "%DEST%"
pause