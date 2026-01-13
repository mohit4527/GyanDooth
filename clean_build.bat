@echo off
echo Cleaning all build caches...
taskkill /f /im java.exe 2>nul
taskkill /f /im gradle.exe 2>nul
taskkill /f /im kotlin.exe 2>nul

timeout /t 3 /nobreak >nul

rmdir /s /q build 2>nul
rmdir /s /q .dart_tool 2>nul
rmdir /s /q android\.gradle 2>nul
rmdir /s /q android\app\build 2>nul
rmdir /s /q "%USERPROFILE%\.gradle\caches" 2>nul
rmdir /s /q "%USERPROFILE%\.kotlin" 2>nul
del /q /s "%TEMP%\kotlin-daemon*" 2>nul

echo Build system cleaned!
