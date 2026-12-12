-- Tahap 3b: kontak. Setelah ini profil tidak lagi terlihat oleh semua orang.
create table if not exists public.contacts (
  owner uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  contact uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (owner, contact),
  check (owner <> contact)
);
alter table public.contacts enable row level security;
revoke all on public.contacts from anon, authenticated;
grant select, delete on public.contacts to authenticated;
grant insert (contact) on public.contacts to authenticated;

drop policy if exists "lihat kontak sendiri" on public.contacts;
create policy "lihat kontak sendiri" on public.contacts for select to authenticated
  using (owner = auth.uid());
drop policy if exists "tambah kontak sendiri" on public.contacts;
create policy "tambah kontak sendiri" on public.contacts for insert to authenticated
  with check (owner = auth.uid());
drop policy if exists "hapus kontak sendiri" on public.contacts;
create policy "hapus kontak sendiri" on public.contacts for delete to authenticated
  using (owner = auth.uid());

-- Profil terlihat hanya untuk: diri sendiri, kontak, dan orang yang pernah berpesan denganmu
drop policy if exists "lihat profil" on public.profiles;
create policy "lihat profil" on public.profiles for select to authenticated using (
  id = auth.uid()
  or exists (select 1 from public.contacts c where c.owner = auth.uid() and c.contact = profiles.id)
  or exists (select 1 from public.chat_messages m
             where (m.sender = auth.uid() and m.recipient = profiles.id)
                or (m.recipient = auth.uid() and m.sender = profiles.id))
);

-- Cari username persis (tidak bisa menjelajah semua pengguna)
create or replace function public.find_user(uname text)
returns table (id uuid, username text, display_name text)
language sql stable security definer set search_path = '' as $$
  select p.id, p.username, p.display_name from public.profiles p
  where p.username = lower(btrim(uname)) and p.id <> auth.uid();
$$;
revoke execute on function public.find_user(text) from public, anon;
grant execute on function public.find_user(text) to authenticated;
