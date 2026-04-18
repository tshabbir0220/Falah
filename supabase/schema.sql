-- Falah MVP schema (Supabase / Postgres)
-- Run in Supabase SQL editor.

-- Extensions
create extension if not exists "uuid-ossp";

-- Core tables
create table if not exists public.goals (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references auth.users (id) on delete cascade,
  statement text not null,
  deadline date not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.routine_items (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references auth.users (id) on delete cascade,
  position int not null check (position >= 0 and position < 4),
  title text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, position)
);

create type public.block_type as enum ('deen', 'work', 'health', 'personal', 'review', 'prayer');

create table if not exists public.calendar_blocks (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references auth.users (id) on delete cascade,
  title text not null,
  type public.block_type not null,
  start_at timestamptz not null,
  end_at timestamptz not null,
  is_locked boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (end_at > start_at)
);

create table if not exists public.block_tasks (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references auth.users (id) on delete cascade,
  block_id uuid not null references public.calendar_blocks (id) on delete cascade,
  title text not null,
  is_done boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Checklists (flexible execution/capture system)
-- A checklist can be independent OR linked to a specific calendar block.
create type public.checklist_type as enum ('independent', 'block_linked');

create table if not exists public.checklists (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references auth.users (id) on delete cascade,
  title text not null,
  type public.checklist_type not null default 'independent',
  linked_block_id uuid null references public.calendar_blocks (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Enforce at most one block-linked checklist per (user, block).
create unique index if not exists checklists_one_per_block_per_user
  on public.checklists (user_id, linked_block_id)
  where linked_block_id is not null;

create table if not exists public.checklist_items (
  id uuid primary key default uuid_generate_v4(),
  checklist_id uuid not null references public.checklists (id) on delete cascade,
  title text not null,
  is_completed boolean not null default false,
  due_date date null,
  order_index int not null default 0,
  -- optional: item can later be assigned/moved into a calendar block
  assigned_block_id uuid null references public.calendar_blocks (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists checklist_items_by_checklist_order
  on public.checklist_items (checklist_id, order_index, created_at);

create type public.prayer_name as enum ('fajr', 'dhuhr', 'asr', 'maghrib', 'isha');

create table if not exists public.prayer_logs (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null,
  prayer public.prayer_name not null,
  adhan_time time not null,
  completed_time time null,
  delay_minutes int null,
  status text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, day, prayer)
);

create table if not exists public.quran_progress (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references auth.users (id) on delete cascade,
  surah int not null,
  ayah int not null,
  translation_enabled boolean not null default true,
  updated_at timestamptz not null default now(),
  unique (user_id)
);

create table if not exists public.dhikr_sessions (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null,
  title text not null,
  count int not null,
  started_at timestamptz not null,
  ended_at timestamptz not null,
  created_at timestamptz not null default now()
);

-- Minimal users profile (optional)
create table if not exists public.users (
  id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

-- RLS
alter table public.goals enable row level security;
alter table public.routine_items enable row level security;
alter table public.calendar_blocks enable row level security;
alter table public.block_tasks enable row level security;
alter table public.checklists enable row level security;
alter table public.checklist_items enable row level security;
alter table public.prayer_logs enable row level security;
alter table public.quran_progress enable row level security;
alter table public.dhikr_sessions enable row level security;
alter table public.users enable row level security;

-- Policies: owner can read/write
create policy "goals_owner_all" on public.goals
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "routine_owner_all" on public.routine_items
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "blocks_owner_all" on public.calendar_blocks
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "tasks_owner_all" on public.block_tasks
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "checklists_owner_all" on public.checklists
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- checklist items are protected via their parent checklist ownership
create policy "checklist_items_owner_all" on public.checklist_items
  for all
  using (
    exists (
      select 1 from public.checklists c
      where c.id = checklist_id and c.user_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.checklists c
      where c.id = checklist_id and c.user_id = auth.uid()
    )
  );

create policy "prayer_logs_owner_all" on public.prayer_logs
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "quran_progress_owner_all" on public.quran_progress
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "dhikr_owner_all" on public.dhikr_sessions
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "users_owner_all" on public.users
  for all using (auth.uid() = id) with check (auth.uid() = id);

