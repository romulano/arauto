@echo off
rem Sobe o arauto no Windows, sem Docker. Faz o mesmo que o iniciar.sh no Linux e no macOS.
rem
rem   iniciar.bat            no terminal (Ctrl+C para sair)
rem   iniciar.bat fundo      em segundo plano, numa janela minimizada; log em arauto.log
rem   iniciar.bat parar      encerra o que esta em segundo plano
rem   iniciar.bat status     esta no ar? qual modelo? quanto ja gastou?
rem   iniciar.bat exportar [arquivo.json]   o historico inteiro em JSON (sem arquivo: na tela)
rem
rem A configuracao fica em arauto.conf, ao lado deste arquivo. Argumentos extras vao direto
rem para o arauto.py: iniciar.bat -m opus -e high
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul

set "AQUI=%~dp0"
set "CONF=%AQUI%arauto.conf"
set "PIDARQ=%AQUI%arauto.pid"
set "LOGARQ=%AQUI%arauto.log"
rem o log em UTF-8, igual ao do Linux (sem isto o Python grava na pagina de codigo do Windows)
set "PYTHONIOENCODING=utf-8"

rem O py.exe escolhe o Python 3 instalado; sem ele, o python do PATH.
set "PY=python"
where py >nul 2>nul && set "PY=py -3"

if not exist "%CONF%" (
  copy "%AQUI%arauto.conf.exemplo" "%CONF%" >nul
  echo criei %CONF% - edite para trocar o modelo
)

if /i "%~1"=="fundo" goto fundo
if /i "%~1"=="parar" goto parar
if /i "%~1"=="status" goto status
if /i "%~1"=="exportar" goto exportar
%PY% "%AQUI%arauto.py" --conf "%CONF%" %*
exit /b %errorlevel%

:fundo
call :rodando
rem (num bloco proprio: o %PIDNUM% so vale depois que o :rodando rodou)
if not errorlevel 1 (
  echo o arauto ja esta no ar ^(pid %PIDNUM%^)
  exit /b 0
)
shift
set "EXTRA="
:juntar
if "%~1"=="" goto subir
set "EXTRA=%EXTRA% %1"
shift
goto juntar
:subir
start "arauto" /min "%COMSPEC%" /c ""%AQUI%iniciar.bat" %EXTRA% --pid "%PIDARQ%" >> "%LOGARQ%" 2>&1"
rem espera o arauto escrever o pid (ou desistir)
for /l %%i in (1,1,20) do (
  if exist "%PIDARQ%" goto subiu
  call :esperar
)
echo o arauto nao subiu; veja %LOGARQ%
powershell -NoProfile -Command "Get-Content -Tail 20 -LiteralPath '%LOGARQ%'"
exit /b 1
:subiu
call :rodando
echo arauto no ar (pid %PIDNUM%), log em %LOGARQ%
exit /b 0

:parar
call :rodando || (echo o arauto nao esta rodando em segundo plano & del "%PIDARQ%" 2>nul & exit /b 0)
rem Apagar o arquivo do pid e o pedido para encerrar: o arauto ve, fecha as portas e
rem limpa o temporario dele. So se ele nao sair em 15s e que vai a forca.
del "%PIDARQ%"
for /l %%i in (1,1,15) do (
  call :vivo || (echo arauto encerrado & exit /b 0)
  call :esperar
)
rem /T leva junto os claude e codex que ele abriu
taskkill /PID %PIDNUM% /T /F >nul
echo arauto encerrado a forca ^(nao respondeu em 15s^)
exit /b 0

:status
set "ADDR=%ARAUTO_ADDR%"
if not defined ADDR for /f "usebackq tokens=1,* delims==" %%a in (`findstr /b /c:"ARAUTO_ADDR=" "%CONF%"`) do set "ADDR=%%b"
if not defined ADDR set "ADDR=127.0.0.1:8765"
for /f "tokens=1 delims=," %%a in ("%ADDR%") do set "ADDR=%%a"
curl.exe -fsS --max-time 5 "http://%ADDR%/healthz" && (echo. & exit /b 0)
echo fora do ar em %ADDR%
exit /b 1

:exportar
set "SAIDA=%~2"
if not defined SAIDA set "SAIDA=-"
%PY% "%AQUI%arauto.py" --conf "%CONF%" --exportar "%SAIDA%"
exit /b %errorlevel%

rem O pid do arquivo ainda e um processo vivo? Deixa o numero em PIDNUM.
:rodando
set "PIDNUM="
if not exist "%PIDARQ%" exit /b 1
set /p PIDNUM=<"%PIDARQ%"
if not defined PIDNUM exit /b 1
:vivo
tasklist /FI "PID eq %PIDNUM%" /NH 2>nul | findstr /r /c:"\<%PIDNUM%\>" >nul
exit /b %errorlevel%

rem Um segundo. O timeout.exe recusa rodar sem teclado (stdin redirecionado); o ping nao.
:esperar
ping -n 2 127.0.0.1 >nul
exit /b 0
