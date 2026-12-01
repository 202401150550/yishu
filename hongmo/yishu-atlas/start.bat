@echo off
cd /d "%~dp0"
echo Starting yishu-atlas at http://127.0.0.1:8081/
echo Press Ctrl+C to stop.
python -m http.server 8081 --directory dist
