@echo off
setlocal EnableExtensions
title Nexos for VirtualBox
chcp 65001 >nul
cd /d "%~dp0"
set "ISO=%~dp0Nexos.iso"
set "URL=https://github.com/andpersan/nexos/releases/latest/download/Nexos.iso"
set "INFO=%TEMP%\nexos-machine.txt"
set "SUM=%TEMP%\nexos-sum.txt"
set "HOMEDIR=%USERPROFILE%\VirtualBox VMs"
set "DISK=%HOMEDIR%\Nexos\Nexos.vdi"
set "PATH=%PATH%;%ProgramFiles%\Oracle\VirtualBox"
if defined VBOX_MSI_INSTALL_PATH set "PATH=%PATH%;%VBOX_MSI_INSTALL_PATH%"

rem --- the disc
if exist "%ISO%" goto haveiso
set "WANT="
curl -fsSL -o "%SUM%" "%URL%.sha256"
if errorlevel 1 goto baddl
for /f "usebackq tokens=1" %%H in ("%SUM%") do set "WANT=%%H"
if not defined WANT goto baddl
echo Downloading Nexos (about 1 GB). If it stops, run this again and it carries on.
curl -fL --retry 5 -C - -o "%ISO%.part" "%URL%"
set "DL=%ERRORLEVEL%"
if not exist "%ISO%.part" goto baddl
echo Checking the download...
certutil -hashfile "%ISO%.part" SHA256 > "%SUM%"
findstr /i /c:"%WANT%" "%SUM%" >nul
if not errorlevel 1 goto goodsum
if not "%DL%"=="0" goto baddl
goto badsum
:goodsum
ren "%ISO%.part" "Nexos.iso"

rem --- the machine
:haveiso
VBoxManage --version >nul 2>&1
if errorlevel 1 goto novb
VBoxManage showvminfo "Nexos" --machinereadable > "%INFO%" 2>nul
if not errorlevel 1 goto exists
echo Making a virtual machine called Nexos...
set /a C=%NUMBER_OF_PROCESSORS%/2
if %C% LSS 2 set C=2
if %C% GTR 6 set C=6
VBoxManage createvm --name "Nexos" --ostype Debian_64 --basefolder "%HOMEDIR%" --register
if errorlevel 1 goto fail
VBoxManage modifyvm "Nexos" --memory 4096 --cpus %C% --vram 128 --graphicscontroller vmsvga --accelerate3d off --mouse usbtablet --ioapic on --rtcuseutc on --nic1 nat --boot1 disk --boot2 dvd --boot3 none --boot4 none
if errorlevel 1 goto failmachine
VBoxManage modifyvm "Nexos" --usb-ohci on >nul 2>&1
VBoxManage modifyvm "Nexos" --audio-enabled on --audio-out on --audio-controller hda >nul 2>&1
VBoxManage setextradata "Nexos" GUI/LastGuestSizeHint 1440,900 >nul 2>&1
goto drives

rem --- it's already there: finish it if it has no drives yet, otherwise start it
:exists
findstr /b /c:"storagecontrollername" "%INFO%" >nul
if not errorlevel 1 goto complete
findstr /b /c:"VMState=" "%INFO%" > "%SUM%"
findstr /c:"running" "%SUM%" >nul
if not errorlevel 1 goto closefirst
findstr /c:"paused" "%SUM%" >nul
if not errorlevel 1 goto closefirst
echo Your Nexos machine has no drives yet. Adding them...
goto drives
:complete
findstr /b /c:"VMState=" "%INFO%" > "%SUM%"
findstr /c:"running" "%SUM%" >nul
if not errorlevel 1 goto already
findstr /c:"paused" "%SUM%" >nul
if not errorlevel 1 goto already
goto run

:drives
if exist "%DISK%" goto havedisk
VBoxManage createmedium disk --filename "%DISK%" --size 40960
if errorlevel 1 goto fail
:havedisk
VBoxManage storagectl "Nexos" --name "SATA" --add sata --controller IntelAhci --portcount 2
if errorlevel 1 goto fail
VBoxManage storageattach "Nexos" --storagectl "SATA" --port 0 --device 0 --type hdd --medium "%DISK%"
if errorlevel 1 goto faildrives
VBoxManage storageattach "Nexos" --storagectl "SATA" --port 1 --device 0 --type dvddrive --medium "%ISO%"
if errorlevel 1 goto faildrives

:run
echo Starting Nexos...
VBoxManage startvm "Nexos"
if errorlevel 1 goto fail
echo.
echo Nexos is starting in its own window. You can close this one.
pause
exit /b 0

:already
echo Nexos is already running. Look for its window.
pause
exit /b 0
:closefirst
echo The Nexos window is open, but the machine still needs its drives.
echo Close that window, choose "Power off the machine", then run this again.
pause
exit /b 1
:novb
echo VirtualBox isn't installed. Get it from https://www.virtualbox.org then run this again.
echo For a USB stick you don't need it: Nexos.iso is ready in this folder.
pause
exit /b 1
:baddl
echo The download didn't finish. Check your internet and that there's 2 GB of free space, then run this again.
pause
exit /b 1
:badsum
del "%ISO%.part"
echo The download was damaged. Run this again to download it fresh.
pause
exit /b 1
:failmachine
VBoxManage unregistervm "Nexos" --delete >nul 2>&1
goto fail
:faildrives
VBoxManage storagectl "Nexos" --name "SATA" --remove >nul 2>&1
:fail
echo.
echo Something went wrong. The message above says what. Take a screenshot of this window.
pause
exit /b 1
