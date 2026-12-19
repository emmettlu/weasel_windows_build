@echo off
setlocal
rem Run from the Weasel checkout. Keep architecture-specific libraries isolated.
set "platform=%~1"
if "%platform%"=="x64" (
  set "arch=x64"
  set "out=output"
  set "libdir=lib64"
) else if "%platform%"=="Win32" (
  set "arch=x86"
  set "out=output\Win32"
  set "libdir=lib"
) else (
  exit /b 2
)
set "deps=%RUNNER_TEMP%\rime-deps-%arch%"
set "build=%RUNNER_TEMP%\rime-build-%arch%"
rem The VS generator selects the installed v143 compiler for each architecture.
rem Compiler identification projects can use Debug runtime checks.
set "release_flags=%MSVC_COMPILE_PARA%"
set "MSVC_COMPILE_PARA="
set VCToolsVersion=
set VCToolsInstallDir=
set INCLUDE=
set "LIB=%BOOST_ROOT%\stage\lib"
set CMAKE_GENERATOR=Visual Studio 17 2022
set CMAKE_GENERATOR_PLATFORM=%platform%
set CMAKE_GENERATOR_TOOLSET=v143
set "common=-DCMAKE_SYSTEM_VERSION=%UCRTVersion% -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_POLICY_DEFAULT_CMP0069=NEW -DCMAKE_POLICY_DEFAULT_CMP0091=NEW -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded -DCMAKE_INTERPROCEDURAL_OPTIMIZATION_RELEASE=ON"
set "common=%common% -DCMAKE_CONFIGURATION_TYPES=Release -DCMAKE_TRY_COMPILE_CONFIGURATION=Release"

call :dependency leveldb "-DLEVELDB_BUILD_TESTS=OFF" "-DLEVELDB_BUILD_BENCHMARKS=OFF" || exit /b 1
call :dependency yaml-cpp "-DYAML_MSVC_SHARED_RT=OFF" "-DYAML_CPP_BUILD_TESTS=OFF" "-DYAML_CPP_BUILD_TOOLS=OFF" "-DYAML_CPP_BUILD_CONTRIB=OFF" || exit /b 1
call :dependency marisa-trie || exit /b 1
if not defined OPENCC_DICT_TOOL set "OPENCC_DICT_TOOL=opencc_dict"
call :dependency opencc "-DUSE_SYSTEM_MARISA=ON" "-DOPENCC_DICT_TOOL=%OPENCC_DICT_TOOL%" || exit /b 1
set "MSVC_COMPILE_PARA="

cmake -S librime -B "%build%" %common% ^
  "-DCMAKE_PREFIX_PATH=%deps%" "-DBOOST_ROOT=%BOOST_ROOT%" ^
  "-DOpencc_LIBRARY:FILEPATH=%deps%\lib\opencc.lib" "-DOpencc_INCLUDE_PATH:PATH=%deps%\include" ^
  "-DLevelDb_LIBRARY:FILEPATH=%deps%\lib\leveldb.lib" "-DLevelDb_INCLUDE_PATH:PATH=%deps%\include" ^
  "-DCMAKE_SHARED_LINKER_FLAGS_RELEASE=/INCREMENTAL:NO /OPT:REF /OPT:ICF=5" ^
  "-DCMAKE_ARCHIVE_OUTPUT_DIRECTORY_RELEASE=%build%\implib" ^
  -DENABLE_LOGGING=OFF -DBUILD_STATIC=ON -DBUILD_SHARED_LIBS=ON -DBUILD_MERGED_PLUGINS=ON -DBUILD_TEST=OFF || exit /b 1
set "MSVC_COMPILE_PARA=%release_flags%"
cmake --build "%build%" --config Release --target rime --parallel -- /p:CLToolPath="%FILTERED_TOOLS%\%platform%" /p:LinkToolPath="%FILTERED_TOOLS%\%platform%" || exit /b 1
copy /y "%build%\bin\Release\rime.dll" "%out%\rime.dll" || exit /b 1
copy /y "%build%\implib\rime.lib" "%libdir%\rime.lib" || exit /b 1
if "%platform%"=="Win32" exit /b 0
copy /y librime\src\rime_*.h include\ || exit /b 1
if not exist output\data\opencc mkdir output\data\opencc
copy /y "%deps%\share\opencc\*.*" output\data\opencc\ || exit /b 1
exit /b 0

:dependency
set "MSVC_COMPILE_PARA="
cmake -S "librime\deps\%1" -B "%build%-%1" %common% ^
  "-DCMAKE_INSTALL_PREFIX=%deps%" "-DCMAKE_PREFIX_PATH=%deps%" ^
  -DBUILD_SHARED_LIBS=OFF -DBUILD_TESTING=OFF %~2 %~3 %~4 %~5 || exit /b 1
set "MSVC_COMPILE_PARA=%release_flags%"
cmake --build "%build%-%1" --config Release --target install --parallel -- /p:CLToolPath="%FILTERED_TOOLS%\%platform%" /p:LinkToolPath="%FILTERED_TOOLS%\%platform%" || exit /b 1
exit /b 0
