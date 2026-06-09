@echo off

REM ============================================================
REM AML Compliance Analytics Pipeline Runner
REM This batch file activates the virtual environment and runs
REM the full Python pipeline.
REM ============================================================

cd /d "%~dp0"

call .venv\Scripts\activate.bat

python main_pipeline.py

pause