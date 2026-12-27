-- Road Rush — Migration from 3 km Track to 8.1 km Big Track
-- Run this in Supabase Dashboard -> SQL Editor if you already deployed schema.sql earlier.

delete from public.race_times;
alter table public.race_times drop constraint if exists race_times_time_ms_check;
alter table public.race_times add constraint race_times_time_ms_check check (time_ms between 140000 and 360000);
