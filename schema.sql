-- POYMAΣA · Rótulo Cocriado
-- Corre este ficheiro uma vez no Supabase: SQL Editor → New query → colar → Run.

-- ---------- Definições da campanha (uma só linha) ----------
create table if not exists public.settings (
  id      int primary key default 1 check (id = 1),
  phase   text not null default 'propostas' check (phase in ('propostas','votacao','edicao')),
  winner  uuid
);
insert into public.settings (id) values (1) on conflict do nothing;

create or replace function public.current_phase() returns text
language sql stable security definer set search_path = public
as $$ select phase from public.settings where id = 1 $$;

-- ---------- Propostas (uma por pessoa) ----------
create table if not exists public.proposals (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null unique default auth.uid() references auth.users(id) on delete cascade,
  author      text not null check (char_length(author) between 1 and 40),
  title       text not null check (char_length(title) between 1 and 60),
  descr       text not null default '' check (char_length(descr) <= 280),
  image_path  text not null default '',
  code        text not null unique check (code ~ '^[A-Z0-9]{5}$'),
  status      text not null default 'pendente' check (status in ('pendente','aprovada','rejeitada')),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);


-- ---------- Votos (um por pessoa, pode ser alterado) ----------
create table if not exists public.votes (
  user_id      uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  proposal_id  uuid not null references public.proposals(id) on delete cascade,
  updated_at   timestamptz not null default now()
);
create index if not exists votes_proposal_idx on public.votes(proposal_id);

-- Contagem pública de votos (não revela quem votou em quê)
create or replace function public.vote_counts()
returns table (proposal_id uuid, votes bigint)
language sql stable security definer set search_path = public
as $$
  select v.proposal_id, count(*)
  from public.votes v join public.proposals p on p.id = v.proposal_id
  where p.status <> 'rejeitada'
  group by v.proposal_id
$$;
grant execute on function public.vote_counts() to anon, authenticated;

-- ---------- Permissões por coluna ----------
-- Ninguém do público pode mexer no estado (status), na fase ou na vencedora.
revoke all on public.settings, public.proposals, public.votes from anon, authenticated;
grant select on public.settings  to anon, authenticated;
grant select on public.proposals to anon, authenticated;
grant insert (author, title, descr, image_path, code) on public.proposals to authenticated;
grant update (author, title, descr, image_path, updated_at) on public.proposals to authenticated;
grant select, insert, update on public.votes to authenticated;

-- ---------- Regras de acesso (RLS) ----------
alter table public.settings  enable row level security;
alter table public.proposals enable row level security;
alter table public.votes     enable row level security;

create policy "settings: todos leem" on public.settings
  for select to anon, authenticated using (true);

create policy "propostas: todos veem as não rejeitadas" on public.proposals
  for select to anon, authenticated
  using (status <> 'rejeitada' or user_id = auth.uid());

create policy "propostas: criar a própria na fase de propostas" on public.proposals
  for insert to authenticated
  with check (user_id = auth.uid() and public.current_phase() = 'propostas');

create policy "propostas: editar a própria na fase de propostas" on public.proposals
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid() and public.current_phase() = 'propostas');

create policy "votos: ver o próprio" on public.votes
  for select to authenticated using (user_id = auth.uid());

create policy "votos: votar na fase de votação" on public.votes
  for insert to authenticated
  with check (
    user_id = auth.uid() and public.current_phase() = 'votacao'
    and exists (select 1 from public.proposals p where p.id = proposal_id and p.status <> 'rejeitada')
  );

create policy "votos: mudar o voto na fase de votação" on public.votes
  for update to authenticated
  using (user_id = auth.uid())
  with check (
    user_id = auth.uid() and public.current_phase() = 'votacao'
    and exists (select 1 from public.proposals p where p.id = proposal_id and p.status <> 'rejeitada')
  );

-- ---------- Armazenamento das ilustrações ----------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('ilustracoes', 'ilustracoes', true, 10485760, array['image/png','image/jpeg','image/webp'])
on conflict (id) do update set public = true, file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy "ilustracoes: cada pessoa envia para a sua pasta" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'ilustracoes' and (storage.foldername(name))[1] = auth.uid()::text);
