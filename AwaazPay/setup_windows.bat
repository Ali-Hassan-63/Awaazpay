@echo off
REM Run once after extracting. Requires Flutter on PATH.
echo [1/3] Generating missing Android wrapper files (existing files are kept)...
call flutter create --platforms=android --org com.awaazpay --project-name awaazpay .
echo [2/3] Fetching packages...
call flutter pub get
echo [3/3] Done. Start an emulator/phone, then run:  flutter run
pause
