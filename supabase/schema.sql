-- ============================================================
-- Portal de Certificados UNINTA - esquema do banco
-- Rode este arquivo inteiro no SQL Editor do Supabase.
-- É idempotente: pode ser executado novamente sem quebrar nada.
-- ============================================================

-- ------------------------------------------------------------
-- 1. Administradores autorizados a publicar
-- ------------------------------------------------------------
create table if not exists public.admins (
  email      text primary key,
  criado_em  timestamptz not null default now()
);

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.admins a
    where lower(a.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );
$$;

-- ------------------------------------------------------------
-- 2. Versões da base (permite histórico e desfazer publicação)
-- ------------------------------------------------------------
create table if not exists public.versoes (
  id          uuid primary key default gen_random_uuid(),
  arquivo     text,
  total       integer not null default 0,
  ativa       boolean not null default false,
  criado_em   timestamptz not null default now(),
  criado_por  text
);

-- Só uma versão pode estar ativa por vez
create unique index if not exists versoes_uma_ativa
  on public.versoes (ativa) where ativa;

-- ------------------------------------------------------------
-- 3. Certificados
-- ------------------------------------------------------------
create table if not exists public.certificados (
  id         bigint generated always as identity primary key,
  versao_id  uuid not null references public.versoes(id) on delete cascade,
  nome       text not null,
  evento     text,
  programa   text,
  semestre   text,
  tipo       text,
  arquivo    text,
  link       text,
  criado_em  timestamptz not null default now()
);

create index if not exists certificados_versao_idx on public.certificados (versao_id);
create index if not exists certificados_nome_idx on public.certificados (lower(nome));
create index if not exists certificados_busca_idx
  on public.certificados using gin (to_tsvector('portuguese', coalesce(nome, '') || ' ' || coalesce(evento, '')));

-- ------------------------------------------------------------
-- 4. Visão pública (somente a versão ativa)
-- ------------------------------------------------------------
drop view if exists public.certificados_publicos;

create view public.certificados_publicos
with (security_invoker = true) as
select
  c.id, c.nome, c.evento, c.programa, c.semestre, c.tipo, c.arquivo, c.link
from public.certificados c
join public.versoes v on v.id = c.versao_id
where v.ativa = true;

grant select on public.certificados_publicos to anon, authenticated;

-- Privilégios de tabela (o Supabase não concede automaticamente em tabelas
-- criadas via SQL; sem isto o PostgREST responde "permission denied").
grant usage on schema public to anon, authenticated;
grant select on public.versoes      to anon, authenticated;
grant select on public.certificados to anon, authenticated;
grant insert, update, delete on public.versoes      to authenticated;
grant insert, update, delete on public.certificados to authenticated;
grant select on public.admins to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- ------------------------------------------------------------
-- 5. RLS: leitura pública só da versão ativa; escrita só admin
-- ------------------------------------------------------------
alter table public.admins       enable row level security;
alter table public.versoes      enable row level security;
alter table public.certificados enable row level security;

-- admins: um admin pode ver a lista de admins; ninguém mais
drop policy if exists admins_select on public.admins;
create policy admins_select on public.admins
  for select to authenticated
  using (public.is_admin());

-- versões
drop policy if exists versoes_select on public.versoes;
create policy versoes_select on public.versoes
  for select to anon, authenticated
  using (ativa = true or public.is_admin());

drop policy if exists versoes_admin on public.versoes;
create policy versoes_admin on public.versoes
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- certificados
drop policy if exists certificados_select on public.certificados;
create policy certificados_select on public.certificados
  for select to anon, authenticated
  using (
    exists (
      select 1 from public.versoes v
      where v.id = versao_id and (v.ativa = true or public.is_admin())
    )
  );

drop policy if exists certificados_admin on public.certificados;
create policy certificados_admin on public.certificados
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- ------------------------------------------------------------
-- 6. Função que ativa uma versão (troca atômica)
-- ------------------------------------------------------------
create or replace function public.publicar_versao(p_versao uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_total integer;
begin
  if not public.is_admin() then
    raise exception 'Apenas administradores podem publicar a base.';
  end if;

  select count(*) into v_total from public.certificados where versao_id = p_versao;
  if v_total = 0 then
    raise exception 'A versão selecionada não possui certificados.';
  end if;

  update public.versoes set ativa = false where ativa = true;
  update public.versoes set ativa = true, total = v_total where id = p_versao;
end;
$$;

-- ------------------------------------------------------------
-- 7. Limpeza: mantém apenas as 5 versões mais recentes
-- ------------------------------------------------------------
create or replace function public.limpar_versoes_antigas()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  removidas integer;
begin
  if not public.is_admin() then
    raise exception 'Apenas administradores podem limpar versões.';
  end if;

  with antigas as (
    select id from public.versoes
    where ativa = false
    order by criado_em desc
    offset 4
  )
  delete from public.versoes v using antigas a where v.id = a.id;

  get diagnostics removidas = row_count;
  return removidas;
end;
$$;

grant execute on function public.publicar_versao(uuid) to authenticated;
grant execute on function public.limpar_versoes_antigas() to authenticated;
revoke execute on function public.publicar_versao(uuid) from anon;
revoke execute on function public.limpar_versoes_antigas() from anon;

-- ------------------------------------------------------------
-- 8. Armazenamento dos PDFs (bucket público de leitura)
-- ------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('certificados', 'certificados', true)
on conflict (id) do update set public = true;

drop policy if exists "certificados leitura publica" on storage.objects;
create policy "certificados leitura publica" on storage.objects
  for select to public
  using (bucket_id = 'certificados');

drop policy if exists "certificados envio admin" on storage.objects;
create policy "certificados envio admin" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'certificados' and public.is_admin());

drop policy if exists "certificados atualizacao admin" on storage.objects;
create policy "certificados atualizacao admin" on storage.objects
  for update to authenticated
  using (bucket_id = 'certificados' and public.is_admin())
  with check (bucket_id = 'certificados' and public.is_admin());

drop policy if exists "certificados remocao admin" on storage.objects;
create policy "certificados remocao admin" on storage.objects
  for delete to authenticated
  using (bucket_id = 'certificados' and public.is_admin());

-- ------------------------------------------------------------
-- 9. Administradores iniciais
-- Troque pelo e-mail da conta que vai publicar (precisa existir
-- em Authentication > Users). Para liberar mais gente, repita.
-- ------------------------------------------------------------
insert into public.admins (email) values ('pesquisaextensaopsicologia@fied.edu.br')
on conflict (email) do nothing;
