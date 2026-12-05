-- مخطط Supabase لتطبيق التمارين. شغّله مرة واحدة في SQL Editor داخل مشروعك.
-- كل جدول محمي بـ RLS: لا يرى أحد إلا صفوفه.
-- ملاحظة: المعرّفات الثابتة (مثل ex_squat) مشتركة بين أجهزتك، والتطبيق شخصي لمستخدم واحد.

create table if not exists public.user_profile (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at bigint not null default 0,
  updated_at bigint not null default 0,
  deleted smallint not null default 0,
  height_cm double precision, start_weight_kg double precision, birth_year integer, sex text,
  activity_factor double precision, start_date text, goal_calories integer, goal_protein_g integer,
  weekly_budget_kcal integer, min_day_kcal integer, min_day_protein_g integer
);
alter table public.user_profile enable row level security;
drop policy if exists "own rows" on public.user_profile;
create policy "own rows" on public.user_profile for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create index if not exists user_profile_updated_idx on public.user_profile (user_id, updated_at);

create table if not exists public.exercises (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at bigint not null default 0,
  updated_at bigint not null default 0,
  deleted smallint not null default 0,
  name text, equipment text, muscle_group text, video_hint text, video_url text, cues text, location text
);
alter table public.exercises enable row level security;
drop policy if exists "own rows" on public.exercises;
create policy "own rows" on public.exercises for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create index if not exists exercises_updated_idx on public.exercises (user_id, updated_at);

create table if not exists public.plans (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at bigint not null default 0,
  updated_at bigint not null default 0,
  deleted smallint not null default 0,
  name text, location text, week_start text, is_active smallint
);
alter table public.plans enable row level security;
drop policy if exists "own rows" on public.plans;
create policy "own rows" on public.plans for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create index if not exists plans_updated_idx on public.plans (user_id, updated_at);

create table if not exists public.plan_days (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at bigint not null default 0,
  updated_at bigint not null default 0,
  deleted smallint not null default 0,
  plan_id text, weekday integer, title text
);
alter table public.plan_days enable row level security;
drop policy if exists "own rows" on public.plan_days;
create policy "own rows" on public.plan_days for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create index if not exists plan_days_updated_idx on public.plan_days (user_id, updated_at);

create table if not exists public.plan_exercises (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at bigint not null default 0,
  updated_at bigint not null default 0,
  deleted smallint not null default 0,
  plan_day_id text, exercise_id text, ord integer, sets integer, reps_min integer, reps_max integer,
  seconds integer, rest_sec integer, note text
);
alter table public.plan_exercises enable row level security;
drop policy if exists "own rows" on public.plan_exercises;
create policy "own rows" on public.plan_exercises for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create index if not exists plan_exercises_updated_idx on public.plan_exercises (user_id, updated_at);

create table if not exists public.workout_sessions (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at bigint not null default 0,
  updated_at bigint not null default 0,
  deleted smallint not null default 0,
  date text, plan_day_id text, duration_min integer, rpe integer, notes text
);
alter table public.workout_sessions enable row level security;
drop policy if exists "own rows" on public.workout_sessions;
create policy "own rows" on public.workout_sessions for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create index if not exists workout_sessions_updated_idx on public.workout_sessions (user_id, updated_at);

create table if not exists public.workout_logs (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at bigint not null default 0,
  updated_at bigint not null default 0,
  deleted smallint not null default 0,
  session_id text, date text, exercise_id text, set_no integer, reps integer, seconds integer,
  weight_kg double precision, notes text
);
alter table public.workout_logs enable row level security;
drop policy if exists "own rows" on public.workout_logs;
create policy "own rows" on public.workout_logs for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create index if not exists workout_logs_updated_idx on public.workout_logs (user_id, updated_at);

create table if not exists public.daily_nutrition (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at bigint not null default 0,
  updated_at bigint not null default 0,
  deleted smallint not null default 0,
  date text, calories integer, protein_g integer, day_type text, note text
);
alter table public.daily_nutrition enable row level security;
drop policy if exists "own rows" on public.daily_nutrition;
create policy "own rows" on public.daily_nutrition for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create index if not exists daily_nutrition_updated_idx on public.daily_nutrition (user_id, updated_at);

create table if not exists public.body_measurements (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at bigint not null default 0,
  updated_at bigint not null default 0,
  deleted smallint not null default 0,
  date text, weight_kg double precision, waist_cm double precision
);
alter table public.body_measurements enable row level security;
drop policy if exists "own rows" on public.body_measurements;
create policy "own rows" on public.body_measurements for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create index if not exists body_measurements_updated_idx on public.body_measurements (user_id, updated_at);

-- v0.3: أعمدة الشرح والحركات الخاصة + جدول الألم
alter table public.exercises add column if not exists anim_key text;
alter table public.exercises add column if not exists steps text;
alter table public.exercises add column if not exists mistakes text;
alter table public.exercises add column if not exists stress text;
alter table public.exercises add column if not exists alternatives text;
alter table public.exercises add column if not exists timed smallint;
alter table public.exercises add column if not exists is_custom smallint;

create table if not exists public.pain_flags (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at bigint not null default 0,
  updated_at bigint not null default 0,
  deleted smallint not null default 0,
  region text, until_date text, note text
);
alter table public.pain_flags enable row level security;
drop policy if exists "own rows" on public.pain_flags;
create policy "own rows" on public.pain_flags for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create index if not exists pain_flags_updated_idx on public.pain_flags (user_id, updated_at);

-- v0.4: صور وعضلات للحركات، قياسات أكثر، الخطوات، سجل الأكل
alter table public.exercises add column if not exists image_key text;
alter table public.exercises add column if not exists muscles text;
alter table public.exercises add column if not exists muscles2 text;
alter table public.exercises add column if not exists category text;
alter table public.exercises add column if not exists level text;
alter table public.exercises add column if not exists easier text;
alter table public.exercises add column if not exists harder text;
alter table public.body_measurements add column if not exists belly_cm double precision;
alter table public.body_measurements add column if not exists chest_cm double precision;
alter table public.body_measurements add column if not exists hip_cm double precision;
alter table public.body_measurements add column if not exists arm_cm double precision;

create table if not exists public.daily_steps (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at bigint not null default 0,
  updated_at bigint not null default 0,
  deleted smallint not null default 0,
  date text, steps integer, source text
);
alter table public.daily_steps enable row level security;
drop policy if exists "own rows" on public.daily_steps;
create policy "own rows" on public.daily_steps for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create index if not exists daily_steps_updated_idx on public.daily_steps (user_id, updated_at);

create table if not exists public.food_logs (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at bigint not null default 0,
  updated_at bigint not null default 0,
  deleted smallint not null default 0,
  date text, name text, qty double precision, calories integer, protein_g integer, meal text
);
alter table public.food_logs enable row level security;
drop policy if exists "own rows" on public.food_logs;
create policy "own rows" on public.food_logs for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create index if not exists food_logs_updated_idx on public.food_logs (user_id, updated_at);
