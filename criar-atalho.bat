@echo off
cd /d "%~dp0"
powershell -NoProfile -Command "$s=(New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Desktop')+'\BANG Servidor.lnk');$s.TargetPath='%~dp0iniciar-teste.bat';$s.WorkingDirectory='%~dp0';$s.IconLocation='%SystemRoot%\System32\shell32.dll,13';$s.Save()"
echo Atalho "BANG Servidor" criado no Desktop.
pause
