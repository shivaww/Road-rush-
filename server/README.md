# Road Rush Multiplayer Backend (Render)

FastAPI + WebSocket server designed for Render's Free Plan (512 MB RAM, 1 worker, in-memory rooms, 15 Hz binary snapshots).

## Deploy on Render
1. Push this folder (or connect your repo with Root Directory = `server`).
2. Render settings:
   - **Build Command:** `pip install -r requirements.txt`
   - **Start Command:** `uvicorn main:app --host 0.0.0.0 --port $PORT --workers 1`
   - **Health Check Path:** `/health`
3. Add Environment Variables in Render Dashboard:
   - `SUPABASE_URL`
   - `SUPABASE_PUBLISHABLE_KEY`
   - `SUPABASE_SECRET_KEY` (server-only, never put in the Godot game)
4. Verify by opening `https://<your-service>.onrender.com/health` -> `{"ok": true}`.
5. Update `SERVER_HTTP_URL` and `SERVER_WS_URL` in `game/autoload/config.gd`.

## Run & Simulate Locally
```bash
pip install -r requirements.txt
pytest -q
uvicorn main:app --host 127.0.0.1 --port 8000 --workers 1
# In another terminal:
python3 tools/bot.py ws://127.0.0.1:8000/ws
```
