@echo off
cd /d "%~dp0"
tasklist | findstr /i "MinecraftLauncher.exe Minecraft.exe javaw.exe" >nul && (
  powershell -NoProfile -Command "Write-Host 'Please close Minecraft and the launcher first, then continue.' -ForegroundColor Yellow"
  pause
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" -Ask
pause
