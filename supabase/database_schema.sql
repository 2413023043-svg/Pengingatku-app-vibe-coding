-- ============================================================================
-- Skema Database Supabase: Aplikasi Pengingat Alarm & Tugas (Alarm Tugas)
-- Jalankan seluruh skrip ini di Supabase SQL Editor.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ----------------------------------------------------------------------------
-- Fungsi Trigger: Perbarui updated_at otomatis saat UPDATE
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = timezone('utc', now());
  RETURN NEW;
END;
$$;

-- ----------------------------------------------------------------------------
-- 1. Tabel profiles
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT,
  display_name TEXT,
  default_snooze_minutes INTEGER NOT NULL DEFAULT 10 CHECK (default_snooze_minutes BETWEEN 1 AND 60),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

DROP TRIGGER IF EXISTS trg_profiles_updated_at ON public.profiles;
CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Trigger otomatis membuat baris profile saat user baru mendaftar
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, email, display_name)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(
      NEW.raw_user_meta_data ->> 'full_name',
      NEW.raw_user_meta_data ->> 'name',
      split_part(COALESCE(NEW.email, 'Pengguna'), '@', 1)
    )
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- ----------------------------------------------------------------------------
-- 2. Tabel reminders
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.reminders (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  note TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL CHECK (category IN ('tugas', 'piket', 'deadline', 'lainnya')),
  is_enabled BOOLEAN NOT NULL DEFAULT true,
  schedule_type TEXT NOT NULL CHECK (schedule_type IN ('once', 'daily', 'weekly')),
  target_datetime TIMESTAMPTZ,
  alarm_hour INTEGER NOT NULL CHECK (alarm_hour BETWEEN 0 AND 23),
  alarm_minute INTEGER NOT NULL CHECK (alarm_minute BETWEEN 0 AND 59),
  repeat_days INTEGER[] NOT NULL DEFAULT '{}',
  pre_reminder_minutes INTEGER[] NOT NULL DEFAULT '{}',
  sound_type TEXT NOT NULL DEFAULT 'default' CHECK (sound_type IN ('default', 'custom')),
  sound_name TEXT NOT NULL DEFAULT 'alarm_default.wav',
  vibrate BOOLEAN NOT NULL DEFAULT true,
  snooze_minutes INTEGER NOT NULL DEFAULT 10 CHECK (snooze_minutes BETWEEN 1 AND 60),
  is_deleted BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now()),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

CREATE INDEX IF NOT EXISTS idx_reminders_user_updated
  ON public.reminders (user_id, updated_at DESC);

CREATE INDEX IF NOT EXISTS idx_reminders_user_active
  ON public.reminders (user_id, is_deleted, is_enabled);

DROP TRIGGER IF EXISTS trg_reminders_updated_at ON public.reminders;
CREATE TRIGGER trg_reminders_updated_at
  BEFORE UPDATE ON public.reminders
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 3. Tabel completion_logs
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.completion_logs (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  reminder_id UUID REFERENCES public.reminders(id) ON DELETE SET NULL,
  reminder_title_snapshot TEXT NOT NULL,
  category_snapshot TEXT NOT NULL CHECK (category_snapshot IN ('tugas', 'piket', 'deadline', 'lainnya')),
  scheduled_at TIMESTAMPTZ,
  completed_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now()),
  status TEXT NOT NULL DEFAULT 'completed' CHECK (status IN ('completed', 'dismissed')),
  is_deleted BOOLEAN NOT NULL DEFAULT false,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

CREATE INDEX IF NOT EXISTS idx_completion_logs_user_completed
  ON public.completion_logs (user_id, completed_at DESC);

DROP TRIGGER IF EXISTS trg_completion_logs_updated_at ON public.completion_logs;
CREATE TRIGGER trg_completion_logs_updated_at
  BEFORE UPDATE ON public.completion_logs
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 4. Kebijakan Row Level Security (RLS)
-- ----------------------------------------------------------------------------
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reminders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.completion_logs ENABLE ROW LEVEL SECURITY;

-- Policies untuk profiles
DROP POLICY IF EXISTS "profiles_select_own" ON public.profiles;
CREATE POLICY "profiles_select_own"
  ON public.profiles FOR SELECT
  USING (auth.uid() = id);

DROP POLICY IF EXISTS "profiles_insert_own" ON public.profiles;
CREATE POLICY "profiles_insert_own"
  ON public.profiles FOR INSERT
  WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "profiles_update_own" ON public.profiles;
CREATE POLICY "profiles_update_own"
  ON public.profiles FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "profiles_delete_own" ON public.profiles;
CREATE POLICY "profiles_delete_own"
  ON public.profiles FOR DELETE
  USING (auth.uid() = id);

-- Policies untuk reminders
DROP POLICY IF EXISTS "reminders_select_own" ON public.reminders;
CREATE POLICY "reminders_select_own"
  ON public.reminders FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "reminders_insert_own" ON public.reminders;
CREATE POLICY "reminders_insert_own"
  ON public.reminders FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "reminders_update_own" ON public.reminders;
CREATE POLICY "reminders_update_own"
  ON public.reminders FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "reminders_delete_own" ON public.reminders;
CREATE POLICY "reminders_delete_own"
  ON public.reminders FOR DELETE
  USING (auth.uid() = user_id);

-- Policies untuk completion_logs
DROP POLICY IF EXISTS "completion_logs_select_own" ON public.completion_logs;
CREATE POLICY "completion_logs_select_own"
  ON public.completion_logs FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "completion_logs_insert_own" ON public.completion_logs;
CREATE POLICY "completion_logs_insert_own"
  ON public.completion_logs FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "completion_logs_update_own" ON public.completion_logs;
CREATE POLICY "completion_logs_update_own"
  ON public.completion_logs FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "completion_logs_delete_own" ON public.completion_logs;
CREATE POLICY "completion_logs_delete_own"
  ON public.completion_logs FOR DELETE
  USING (auth.uid() = user_id);
