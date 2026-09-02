@echo off
REM ============================================================
REM  VeneraLite 统一构建脚本 (Pure Android, 无桌面代码)
REM  用法: 双击运行 或 命令行 build_apk.cmd [--arm64]
REM  --arm64 : 额外生成仅 arm64-v8a 的 split APK
REM
REM  关键环境:
REM  - Flutter 构建走 dart.exe 直调 flutter_tools.snapshot (flutter.bat 会卡死)
REM  - FLUTTER_ROOT 必须设置! cargokit(rhttp) 的 run_build_tool.cmd 用
REM    %FLUTTER_ROOT%\bin\cache\dart-sdk\bin\dart 拼 dart 路径, 未设置时
REM    Rust 编译会"静默假成功", APK 缺失 librhttp.so 运行时崩溃
REM    (构建后必查: unzip -l app-release.apk | grep librhttp)
REM  - cargo 需在 PATH(rhttp Rust 编译)
REM  - 国内镜像 PUB_HOSTED_URL / FLUTTER_STORAGE_BASE_URL
REM  - 若在 E: 盘构建遇到文件覆盖/rename 失败, 把本工程复制到
REM    C:\Users\Administrator\AppData\Local\Temp\ 下再构建
REM ============================================================
setlocal

set "FLUTTER_ROOT=E:\flutter_work\flutter\flutter"
set "DART=%FLUTTER_ROOT%\bin\cache\dart-sdk\bin\dart.exe"
set "SNAPSHOT=%FLUTTER_ROOT%\bin\cache\flutter_tools.snapshot"
set "PROJ=%~dp0"
set "CARGO=C:\Users\Administrator\.cargo\bin"
set "PY=C:\Users\Administrator\AppData\Local\Programs\Python\Python313\python.exe"
if not exist "%PY%" set "PY=python"

if not exist "%DART%" (
  echo [错误] 未找到 dart.exe: %DART%
  exit /b 1
)

set "PUB_HOSTED_URL=https://pub.flutter-io.cn"
set "FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn"
set "PATH=%CARGO%;%PATH%"

echo [1/4] 校验 rhttp Rust 编译产物...
set RHTTP_OK=0
if exist "%PROJ%build\rhttp\jniLibs\release\arm64-v8a\librhttp.so" set RHTTP_OK=1
if "%RHTTP_OK%"=="0" (
  echo [警告] build\rhttp\jniLibs 下没有 Rust 产物, 本次构建将完整编译
  echo        librhttp.so (首次约 15-30 分钟). 若想跳过, 可把
  echo        之前构建副本的 build\rhttp 整个目录复制过来复用.
)

echo [2/4] flutter pub get...
cd /d "%PROJ%"
"%DART%" "%SNAPSHOT%" pub get
if errorlevel 1 (
  echo [错误] pub get 失败
  exit /b 1
)

echo [3/4] 构建 release APK...
"%DART%" "%SNAPSHOT%" build apk --release
if errorlevel 1 (
  echo [错误] 构建失败
  exit /b 1
)

echo [4/4] 校验产物...
set "APK=%PROJ%build\app\outputs\flutter-apk\app-release.apk"
if not exist "%APK%" (
  echo [错误] 未找到产物 APK
  exit /b 1
)
for %%F in ("%APK%") do echo   产物: %%~fF (%%~zF bytes)

REM 防"假成功漏库": rhttp 的 Rust 库 librhttp.so 若未打入, 运行时 HTTP 必崩
"%PY%" -c "import zipfile,sys; n=[x for x in zipfile.ZipFile(sys.argv[1]).namelist() if x.endswith('librhttp.so')]; sys.exit(0 if len(n)>=3 else 1)" "%APK%"
if errorlevel 1 (
  echo [错误] APK 缺少 librhttp.so! cargokit Rust 编译未生效,
  echo        请确认 FLUTTER_ROOT 已设置后重试
  exit /b 1
)
echo   校验通过: librhttp.so 三 ABI 已打入

if "%1"=="--arm64" (
  echo [可选] 生成 arm64 split APK...
  "%DART%" "%SNAPSHOT%" build apk --release --target-platform android-arm64 --split-per-abi
)

echo.
echo [完成] 构建成功! 产物位于:
echo   %PROJ%build\app\outputs\flutter-apk\
endlocal
pause
