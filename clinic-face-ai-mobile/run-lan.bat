@echo off
REM Run the clinic-face-ai backend on the LOCAL NETWORK so the phone app
REM can reach it. Copy this file next to run.bat in the clinic-face-ai folder.
REM The phone then points at http://<your-PC-LAN-IP>:8000
REM (find the IP with: ipconfig  ->  IPv4 Address)
REM Windows Firewall will ask once: choose Allow.
python -m uvicorn app:app --reload --host 0.0.0.0 --port 8000
