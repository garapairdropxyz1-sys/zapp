-- Tahap 3: chat pribadi. Tabel baru, tabel "messages" lama tidak disentuh.
create table if not exists public.chat_messages (
  id uuid primary key,
  sender uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  recipient uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(btrim(body)) between 1 and 4000),
  created_at timestamptz not null default now(),
  delivered_at timestamptz,
  read_at timestamptz,
  check (recipient <> sender)
);
create index if not exists chat_messages_recipient_idx on public.chat_messages (recipient, sender, read_at);
create index if not exists chat_messages_created_idx on public.chat_messages (created_at desc);

alter table public.chat_messages enable row level security;
revoke all on public.chat_messages from anon, authenticated;
grant select on public.chat_messages to authenticated;
grant insert (id, recipient, body) on public.chat_messages to authenticated;

drop policy if exists "baca pesan sendiri" on public.chat_messages;
create policy "baca pesan sendiri" on public.chat_messages for select to authenticated
  using (auth.uid() in (sender, recipient));
drop policy if exists "kirim sebagai diri sendiri" on public.chat_messages;
create policy "kirim sebagai diri sendiri" on public.chat_messages for insert to authenticated
  with check (sender = auth.uid());

-- Centang: hanya penerima yang boleh menandai
create or replace function public.chat_mark_delivered() returns void
language sql security definer set search_path = '' as $$
  update public.chat_messages set delivered_at = now()
  where recipient = auth.uid() and delivered_at is null;
$$;
create or replace function public.chat_mark_read(peer uuid) returns void
language sql security definer set search_path = '' as $$
  update public.chat_messages set read_at = now(), delivered_at = coalesce(delivered_at, now())
  where recipient = auth.uid() and sender = peer and read_at is null;
$$;
revoke execute on function public.chat_mark_delivered(), public.chat_mark_read(uuid) from public, anon;
grant execute on function public.chat_mark_delivered(), public.chat_mark_read(uuid) to authenticated;

do $$ begin
  alter publication supabase_realtime add table public.chat_messages;
exception when duplicate_object then null; end $$;
