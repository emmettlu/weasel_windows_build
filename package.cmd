@echo off
setlocal
rem Run from the Weasel output directory.
set "arch=%~1"
set "runtime=."
if "%arch%"=="x86" (
  set "runtime=Win32"
) else if not "%arch%"=="x64" (
  exit /b 2
)
set "stage=%RUNNER_TEMP%\weasel-%arch%"
set "archive=%GITHUB_WORKSPACE%\%PROJECT_BIN%_Windows-%arch%-%ISA%.zip"
mkdir "%stage%" || exit /b 1
for %%F in (WeaselSetup.exe weasel.dll weasel.ime LICENSE.txt 7z.dll 7z.exe 7-zip-license.txt curl.exe curl-ca-bundle.crt COPYING-curl.txt rime-install.bat rime-install-config.bat) do (
  copy /y "%%F" "%stage%\" >nul || exit /b 1
)
if "%arch%"=="x64" (
  for %%F in (weaselx64.dll weaselx64.ime) do (
    copy /y "%%F" "%stage%\" >nul || exit /b 1
  )
)
for %%F in (WeaselServer.exe WeaselDeployer.exe rime.dll) do (
  copy /y "%runtime%\%%F" "%stage%\" >nul || exit /b 1
)
mkdir "%stage%\data\opencc" || exit /b 1
mkdir "%stage%\data\preview" || exit /b 1
for %%F in (data\*.yaml data\*.txt data\*.gram) do (
  if exist "%%F" copy /y "%%F" "%stage%\data\" >nul || exit /b 1
)
for %%F in (data\opencc\*.json data\opencc\*.ocd*) do (
  copy /y "%%F" "%stage%\data\opencc\" >nul || exit /b 1
)
copy /y data\preview\*.png "%stage%\data\preview\" >nul || exit /b 1
set "sevenzip=%ProgramFiles%\7-Zip\7z.exe"
pushd "%stage%" || exit /b 1
"%sevenzip%" a -tzip -mm=Deflate "%archive%" * -bso0 || exit /b 1
popd
"%sevenzip%" x "%archive%" "-o%stage%-check" -y -bso0 || exit /b 1
