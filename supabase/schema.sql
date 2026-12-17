-- KAI cloud workspace schema (Supabase / PostgreSQL)
-- Run this entire file in Supabase Dashboard > SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.kai_workspaces (
  id uuid primary key default gen_random_uuid(),
  name text not null default 'My workspace',
  owner_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
create table if not exists public.kai_workspace_members (
  workspace_id uuid not null references public.kai_workspaces(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','admin','member')),
  joined_at timestamptz not null default now(),
  primary key (workspace_id,user_id)
);
create table if not exists public.kai_workspace_data (
  workspace_id uuid primary key references public.kai_workspaces(id) on delete cascade,
  data jsonb not null default '{"tasks":[],"projects":[]}'::jsonb,
  updated_by uuid references auth.users(id),
  updated_at timestamptz not null default now()
);
create table if not exists public.kai_invites (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.kai_workspaces(id) on delete cascade,
  invite_code text not null unique,
  created_by uuid not null references auth.users(id) on delete cascade,
  expires_at timestamptz not null default (now() + interval '7 days'),
  created_at timestamptz not null default now()
);

alter table public.kai_workspaces enable row level security;
alter table public.kai_workspace_members enable row level security;
alter table public.kai_workspace_data enable row level security;
alter table public.kai_invites enable row level security;

create or replace function public.kai_is_member(wid uuid)
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from kai_workspace_members where workspace_id=wid and user_id=auth.uid()) $$;

drop policy if exists "workspace members can view workspace" on public.kai_workspaces;
create policy "workspace members can view workspace" on public.kai_workspaces for select using (public.kai_is_member(id));
drop policy if exists "signed-in users can create workspaces" on public.kai_workspaces;
create policy "signed-in users can create workspaces" on public.kai_workspaces for insert to authenticated with check (owner_id=auth.uid());
drop policy if exists "workspace owners can update" on public.kai_workspaces;
create policy "workspace owners can update" on public.kai_workspaces for update using (owner_id=auth.uid()) with check (owner_id=auth.uid());
drop policy if exists "members can view membership" on public.kai_workspace_members;
create policy "members can view membership" on public.kai_workspace_members for select using (public.kai_is_member(workspace_id));
-- Membership is only granted by the workspace-creation trigger or kai_accept_invite().
drop policy if exists "users can join themselves" on public.kai_workspace_members;
drop policy if exists "owners can manage members" on public.kai_workspace_members;
create policy "owners can manage members" on public.kai_workspace_members for delete using (exists(select 1 from kai_workspaces w where w.id=kai_workspace_members.workspace_id and w.owner_id=auth.uid()));
drop policy if exists "members can read workspace data" on public.kai_workspace_data;
create policy "members can read workspace data" on public.kai_workspace_data for select using (public.kai_is_member(workspace_id));
drop policy if exists "members can update workspace data" on public.kai_workspace_data;
create policy "members can update workspace data" on public.kai_workspace_data for update using (public.kai_is_member(workspace_id)) with check (public.kai_is_member(workspace_id));
drop policy if exists "members can create workspace data" on public.kai_workspace_data;
create policy "members can create workspace data" on public.kai_workspace_data for insert to authenticated with check (public.kai_is_member(workspace_id));
drop policy if exists "workspace members can view invites" on public.kai_invites;
create policy "workspace members can view invites" on public.kai_invites for select using (public.kai_is_member(workspace_id));
drop policy if exists "owners and admins can create invites" on public.kai_invites;
create policy "owners and admins can create invites" on public.kai_invites for insert to authenticated with check (exists(select 1 from kai_workspace_members m where m.workspace_id=kai_invites.workspace_id and m.user_id=auth.uid() and m.role in ('owner','admin')));

create or replace function public.kai_accept_invite(code text)
returns uuid language plpgsql security definer set search_path=public
as $$
declare target uuid;
begin
  if auth.uid() is null then raise exception 'Please sign in first'; end if;
  select workspace_id into target from public.kai_invites where invite_code=code and expires_at>now();
  if target is null then raise exception 'Invite code is invalid or expired'; end if;
  insert into public.kai_workspace_members(workspace_id,user_id,role)
  values(target,auth.uid(),'member') on conflict do nothing;
  return target;
end; $$;
grant execute on function public.kai_accept_invite(text) to authenticated;

-- Each authenticated user creates their own workspace. The owner ID is never accepted from the browser.
create or replace function public.kai_create_workspace(workspace_name text default 'My workspace')
returns uuid
language plpgsql
security definer
set search_path = public
as $
declare new_id uuid;
begin
  if auth.uid() is null then raise exception 'You must be signed in'; end if;
  insert into public.kai_workspaces(name, owner_id)
  values (coalesce(nullif(trim(workspace_name), ''), 'My workspace'), auth.uid())
  returning id into new_id;
  return new_id;
end;
$;
revoke all on function public.kai_create_workspace(text) from public;
grant execute on function public.kai_create_workspace(text) to authenticated;

-- Workspace creator becomes owner automatically.
create or replace function public.kai_add_owner()
returns trigger language plpgsql security definer set search_path=public
as $$ begin
  insert into public.kai_workspace_members(workspace_id,user_id,role) values(new.id,new.owner_id,'owner');
  insert into public.kai_workspace_data(workspace_id,data) values(new.id,'{"tasks":[],"projects":[]}'::jsonb);
  return new;
end; $$;
drop trigger if exists kai_workspace_created on public.kai_workspaces;
create trigger kai_workspace_created after insert on public.kai_workspaces
for each row execute function public.kai_add_owner();

-- Enable live change events for shared workspace updates (safe to run more than once).
do $$ begin
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='kai_workspace_data') then
    alter publication supabase_realtime add table public.kai_workspace_data;
  end if;
end $$;
