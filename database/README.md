# Road Rush — Supabase Database Setup

1. Create a free project at https://supabase.com.
2. Go to **Authentication -> Providers** and enable **Anonymous Sign-Ins**.
3. Go to **SQL Editor**, paste the contents of `schema.sql`, and click **Run**.
4. Copy your project credentials from **Settings -> API**:
   - `SUPABASE_URL` -> put in Render env vars and `game/autoload/config.gd`
   - `SUPABASE_PUBLISHABLE_KEY` (anon key) -> put in Render env vars and `game/autoload/config.gd`
   - `SUPABASE_SECRET_KEY` (service_role key) -> put in **Render env vars ONLY** (never in the game)
