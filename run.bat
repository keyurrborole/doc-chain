@echo off
setlocal EnableExtensions

set "ROOT=%~dp0"
cd /d "%ROOT%"
set "LOCAL_RPC=http://127.0.0.1:8545"
set "LOCAL_PRIVATE_KEY=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"
set "DEPLOY_LOG=%TEMP%\docverify_deploy.log"
set "DEPLOY_ADDR="
set "HARDHAT_DISABLE_TELEMETRY_PROMPT=true"
set "HARDHAT_DISABLE_TELEMETRY=true"
set "RPC_READY=0"

echo ==========================================
echo   DocVerify one-tap launcher
echo ==========================================

where npm >nul 2>nul
if errorlevel 1 (
  echo [ERROR] npm is not installed or not on PATH.
  echo Install Node.js LTS and rerun this file.
  pause
  exit /b 1
)

where python >nul 2>nul
if errorlevel 1 (
  echo [ERROR] Python is not installed or not on PATH.
  echo Install Python 3.10+ and rerun this file.
  pause
  exit /b 1
)

if not exist "%ROOT%.venv\Scripts\python.exe" (
  echo [SETUP] Creating Python virtual environment...
  python -m venv "%ROOT%.venv"
)

echo [SETUP] Installing backend Python packages...
"%ROOT%.venv\Scripts\python.exe" -m pip install --disable-pip-version-check -q flask flask-cors web3 python-dotenv qrcode pillow

if not exist "%ROOT%frontend\node_modules" (
  echo [SETUP] Installing frontend npm packages...
  pushd "%ROOT%frontend"
  call npm install
  popd
)

if not exist "%ROOT%contracts\node_modules" (
  echo [SETUP] Installing contracts npm packages...
  pushd "%ROOT%contracts"
  call npm install
  popd
)

echo [RUN] Starting local blockchain on http://127.0.0.1:8545 ...
start "DocVerify Blockchain" cmd /k "set HARDHAT_DISABLE_TELEMETRY_PROMPT=true && set HARDHAT_DISABLE_TELEMETRY=true && cd /d "%ROOT%contracts" && npm run node"

echo [WAIT] Waiting for local blockchain RPC readiness...
for /l %%I in (1,1,30) do (
  powershell -NoProfile -Command "$body = '{\"jsonrpc\":\"2.0\",\"method\":\"eth_chainId\",\"params\":[],\"id\":1}'; try { $resp = Invoke-RestMethod -Uri 'http://127.0.0.1:8545' -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 2; if ($resp.result) { exit 0 } else { exit 1 } } catch { exit 1 }" >nul 2>nul
  if not errorlevel 1 (
    set "RPC_READY=1"
    goto :rpc_ready
  )
  ping 127.0.0.1 -n 2 >nul
)

:rpc_ready
if not "%RPC_READY%"=="1" (
  echo [ERROR] Local blockchain RPC did not become ready at http://127.0.0.1:8545
  echo Check the "DocVerify Blockchain" terminal for startup errors.
  pause
  exit /b 1
)

echo [RUN] Deploying DocumentVerifier contract...
pushd "%ROOT%contracts"
call npm run deploy:local > "%DEPLOY_LOG%" 2>&1
popd

for /f "tokens=2 delims==" %%A in ('findstr /b /c:"DOCUMENT_VERIFIER_ADDRESS=" "%DEPLOY_LOG%"') do set "DEPLOY_ADDR=%%A"

if "%DEPLOY_ADDR%"=="" (
  echo [ERROR] Contract deployment failed. Check output below:
  type "%DEPLOY_LOG%"
  pause
  exit /b 1
)

echo [SETUP] Writing backend configuration...
(
  echo RPC_URL=%LOCAL_RPC%
  echo CONTRACT_ADDRESS=%DEPLOY_ADDR%
  echo PRIVATE_KEY=%LOCAL_PRIVATE_KEY%
) > "%ROOT%backend\.env"

echo [RUN] Starting backend on http://127.0.0.1:5000 ...
start "DocVerify Backend" cmd /k "cd /d "%ROOT%backend" && "%ROOT%.venv\Scripts\python.exe" app.py"

echo [RUN] Starting frontend on http://localhost:3000 ...
start "DocVerify Frontend" cmd /k "cd /d "%ROOT%frontend" && npm start"

echo.
echo Done. Three windows were opened: blockchain, backend, and frontend.
echo Close those windows to stop the project.
exit /b 0
