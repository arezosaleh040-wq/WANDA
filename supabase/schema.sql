-- WANDA Supabase schema
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'کاربر وندا',
  created_at timestamptz not null default now()
);

create table if not exists public.chats (
  id uuid primary key default gen_random_uuid(),
  private_key text not null unique,
  members uuid[] not null,
  member_names jsonb not null default '{}'::jsonb,
  last_message text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint chats_two_members check (cardinality(members) = 2)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  chat_id uuid not null references public.chats(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  text text not null check (char_length(text) between 1 and 5000),
  created_at timestamptz not null default now()
);

create index if not exists chats_members_gin on public.chats using gin(members);
create index if not exists messages_chat_created on public.messages(chat_id, created_at);

-- Prevent chat identity and membership from being changed after creation.
create or replace function public.keep_chat_members_immutable()
returns trigger language plpgsql as $$
begin
  if new.private_key <> old.private_key
     or new.members <> old.members
     or new.member_names <> old.member_names then
    raise exception 'Chat identity and membership cannot be changed';
  end if;
  return new;
end;
$$;
drop trigger if exists chats_immutable_members on public.chats;
create trigger chats_immutable_members before update on public.chats
for each row execute function public.keep_chat_members_immutable();

alter table public.profiles enable row level security;
alter table public.chats enable row level security;
alter table public.messages enable row level security;

drop policy if exists "profiles visible to authenticated users" on public.profiles;
create policy "profiles visible to authenticated users" on public.profiles
for select to authenticated using (true);
drop policy if exists "users insert own profile" on public.profiles;
create policy "users insert own profile" on public.profiles
for insert to authenticated with check (auth.uid() = id);
drop policy if exists "users update own profile" on public.profiles;
create policy "users update own profile" on public.profiles
for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "members read chats" on public.chats;
create policy "members read chats" on public.chats
for select to authenticated using (auth.uid() = any(members));
drop policy if exists "users create own two person chats" on public.chats;
create policy "users create own two person chats" on public.chats
for insert to authenticated with check (
  auth.uid() = any(members)
  and cardinality(members) = 2
  and members[1] <> members[2]
);
drop policy if exists "members update chats" on public.chats;
create policy "members update chats" on public.chats
for update to authenticated using (auth.uid() = any(members))
with check (auth.uid() = any(members));

drop policy if exists "members read messages" on public.messages;
create policy "members read messages" on public.messages
for select to authenticated using (
  exists (select 1 from public.chats c where c.id = chat_id and auth.uid() = any(c.members))
);
drop policy if exists "members send own messages" on public.messages;
create policy "members send own messages" on public.messages
for insert to authenticated with check (
  sender_id = auth.uid()
  and exists (select 1 from public.chats c where c.id = chat_id and auth.uid() = any(c.members))
);

-- Realtime delivery of chat-list and message changes.
do $
begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'messages') then
    alter publication supabase_realtime add table public.messages;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'chats') then
    alter publication supabase_realtime add table public.chats;
  end if;
end $;
