@echo off
setlocal EnableExtensions
title Nexos for VirtualBox
chcp 65001 >nul
cd /d "%~dp0"
set "ISO=%~dp0Nexos.iso"
set "URL=https://github.com/andpersan/nexos/releases/latest/download/Nexos.iso"
set "GOT="
set "VB=%ProgramFiles%\Oracle\VirtualBox\VBoxManage.exe"
if defined VBOX_MSI_INSTALL_PATH if exist "%VBOX_MSI_INSTALL_PATH%VBoxManage.exe" set "VB=%VBOX_MSI_INSTALL_PATH%VBoxManage.exe"
if exist "%ISO%" goto haveiso
curl -fsSL -o "%ISO%.sha256" "%URL%.sha256" || goto baddl
for /f "usebackq tokens=1" %%H in ("%ISO%.sha256") do set "WANT=%%H"
del "%ISO%.sha256"
echo Downloading Nexos (about 1 GB). If it stops, run this again and it carries on.
curl -fL --retry 5 -C - -o "%ISO%.part" "%URL%"
set "DL=%ERRORLEVEL%"
if not exist "%ISO%.part" goto baddl
echo Checking the download...
for /f "skip=1 delims=" %%H in ('certutil -hashfile "%ISO%.part" SHA256') do if not defined GOT set "GOT=%%H"
set "GOT=%GOT: =%"
if /i "%GOT%"=="%WANT%" goto goodsum
if not "%DL%"=="0" goto baddl
goto badsum
:goodsum
ren "%ISO%.part" "Nexos.iso"
:haveiso
if not exist "%VB%" goto novb
"%VB%" showvminfo "Nexos" >nul 2>&1 && goto run
echo Making a virtual machine called Nexos...
set /a C=%NUMBER_OF_PROCESSORS%/2
if %C% LSS 2 set C=2
if %C% GTR 6 set C=6
"%VB%" createvm --name "Nexos" --ostype Debian_64 --register || goto fail
set MADE=1
"%VB%" modifyvm "Nexos" --memory 4096 --cpus %C% --vram 128 --graphicscontroller vmsvga --accelerate3d off --mouse usbtablet --ioapic on --rtcuseutc on --nic1 nat --boot1 disk --boot2 dvd --boot3 none --boot4 none || goto fail
"%VB%" modifyvm "Nexos" --usb-ohci on >nul 2>&1
"%VB%" modifyvm "Nexos" --audio-enabled on --audio-out on --audio-controller hda >nul 2>&1
"%VB%" setextradata "Nexos" GUI/LastGuestSizeHint 1440,900 >nul
for /f "tokens=2 delims==" %%F in ('""%VB%" showvminfo "Nexos" --machinereadable" ^| findstr /b "CfgFile="') do set "CFG=%%~F"
for %%F in ("%CFG:\\=\%") do set "DIR=%%~dpF"
if not exist "%DIR%" set "DIR=%USERPROFILE%\VirtualBox VMs\Nexos\"
"%VB%" createmedium disk --filename "%DIR%Nexos.vdi" --size 40960 || goto fail
"%VB%" storagectl "Nexos" --name SATA --add sata --controller IntelAhci --portcount 2 || goto fail
"%VB%" storageattach "Nexos" --storagectl SATA --port 0 --device 0 --type hdd --medium "%DIR%Nexos.vdi" || goto fail
"%VB%" storageattach "Nexos" --storagectl SATA --port 1 --device 0 --type dvddrive --medium "%ISO%" || goto fail
:run
echo Starting Nexos...
"%VB%" startvm "Nexos" || goto fail
exit /b 0
:novb
echo VirtualBox isn't installed. Get it from https://www.virtualbox.org then run this again.
echo For a USB stick you don't need it: Nexos.iso is ready in this folder.
pause & exit /b 1
:baddl
echo The download didn't finish. Check your internet and that there's 2 GB of free space, then run this again.
pause & exit /b 1
:badsum
del "%ISO%.part"
echo The download was damaged. Run this again to download it fresh.
pause & exit /b 1
:fail
echo.
if defined MADE "%VB%" unregistervm "Nexos" --delete >nul 2>&1
echo Something went wrong. The message above says what.
pause & exit /b 1
