@echo off
chcp 65001 >nul
set "PY="
py -3 -c "" >nul 2>nul && set "PY=py -3"
if not defined PY python -c "" >nul 2>nul && set "PY=python"
if defined PY goto run

echo Нужен Python 3, на этом компьютере его нет.
choice /c YN /n /m "Установить его сейчас средствами Windows? Y - да, N - нет: "
if errorlevel 2 goto end
winget install -e --id Python.Python.3.13
echo.
echo Когда Python установится, закройте это окно и запустите файл ещё раз.
goto end

:run
%PY% -X utf8 "%~dp0mods\install.py" %*

:end
pause
