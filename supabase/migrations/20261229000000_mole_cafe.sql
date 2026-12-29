-- Mole Café: sincronização entre aparelhos, sem login (decisão da Naru).
-- A chave pública pode ler, criar e editar; não pode apagar linhas nem fotos.

create table public.cafes (
  id text primary key,
  data jsonb,
  deleted boolean not null default false,
  updated_at timestamptz not null default clock_timestamp()
);
create table public.shots (like public.cafes including all);

create index cafes_updated_at on public.cafes (updated_at);
create index shots_updated_at on public.shots (updated_at);

-- updated_at sempre vem do servidor (o relógio do aparelho pode estar errado)
create function public.touch_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin new.updated_at := clock_timestamp(); return new; end $$;
create trigger cafes_touch before insert or update on public.cafes for each row execute function public.touch_updated_at();
create trigger shots_touch before insert or update on public.shots for each row execute function public.touch_updated_at();

alter table public.cafes enable row level security;
alter table public.shots enable row level security;

revoke all on public.cafes, public.shots from anon, authenticated;
grant select, insert, update on public.cafes, public.shots to anon, authenticated;

create policy "ler" on public.cafes for select to anon, authenticated using (true);
create policy "criar" on public.cafes for insert to anon, authenticated with check (true);
create policy "editar" on public.cafes for update to anon, authenticated using (true) with check (true);
create policy "ler" on public.shots for select to anon, authenticated using (true);
create policy "criar" on public.shots for insert to anon, authenticated with check (true);
create policy "editar" on public.shots for update to anon, authenticated using (true) with check (true);

-- Fotos: bucket público para leitura; envio só de imagem até 2 MB; sem sobrescrever nem apagar.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', true, 2097152, array['image/jpeg','image/png']);
create policy "enviar foto" on storage.objects for insert to anon, authenticated with check (bucket_id = 'photos');
