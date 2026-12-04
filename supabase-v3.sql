-- =====================================================================
-- Fundo Ashwin · Versión 3: Facturas, Créditos y Ficha del ganado
-- Ejecutar UNA vez en Supabase → SQL Editor → New query → Run
-- Solo usuarios con sesión iniciada pueden ver o cambiar estos datos.
-- =====================================================================

-- ---------- Facturas ----------
create table if not exists public.facturas (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  tipo text not null check (tipo in ('recibida','emitida')),
  serie_numero text,
  ruc text,
  razon_social text not null,
  fecha_emision date not null default current_date,
  fecha_vencimiento date,
  area text,
  categoria text,
  descripcion text,
  subtotal numeric(12,2) not null default 0,
  igv numeric(12,2) not null default 0,
  total numeric(12,2) not null,
  estado text not null default 'Pendiente' check (estado in ('Pendiente','Pagada')),
  fecha_pago date,
  archivo_path text,
  movimiento_id text
);

-- ---------- Créditos y cuotas ----------
create table if not exists public.creditos (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  entidad text not null,
  monto numeric(12,2) not null,
  num_cuotas int not null,
  monto_cuota numeric(12,2) not null,
  area text,
  notas text
);

create table if not exists public.cuotas (
  id uuid primary key default gen_random_uuid(),
  credito_id uuid not null references public.creditos(id) on delete cascade,
  numero int not null,
  fecha_pago date not null,
  monto numeric(12,2) not null,
  pagado boolean not null default false,
  fecha_pagado date,
  movimiento_id text
);
create index if not exists cuotas_credito_idx on public.cuotas(credito_id);

-- ---------- Seguridad (RLS): solo usuarios con sesión ----------
alter table public.facturas enable row level security;
alter table public.creditos enable row level security;
alter table public.cuotas   enable row level security;

drop policy if exists "facturas_auth" on public.facturas;
create policy "facturas_auth" on public.facturas for all to authenticated using (true) with check (true);
drop policy if exists "creditos_auth" on public.creditos;
create policy "creditos_auth" on public.creditos for all to authenticated using (true) with check (true);
drop policy if exists "cuotas_auth" on public.cuotas;
create policy "cuotas_auth" on public.cuotas for all to authenticated using (true) with check (true);

-- ---------- Carpeta privada para fotos/PDF de facturas ----------
insert into storage.buckets (id, name, public)
values ('facturas', 'facturas', false)
on conflict (id) do nothing;

drop policy if exists "facturas_files_select" on storage.objects;
create policy "facturas_files_select" on storage.objects for select to authenticated using (bucket_id = 'facturas');
drop policy if exists "facturas_files_insert" on storage.objects;
create policy "facturas_files_insert" on storage.objects for insert to authenticated with check (bucket_id = 'facturas');
drop policy if exists "facturas_files_delete" on storage.objects;
create policy "facturas_files_delete" on storage.objects for delete to authenticated using (bucket_id = 'facturas');

-- ---------- Ficha del ganado (reproducción y sanidad) ----------
alter table public.ganado add column if not exists nombre text;
alter table public.ganado add column if not exists raza text;

create table if not exists public.eventos_ganado (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  ganado_id text not null,
  tipo text not null,
  fecha date not null,
  detalle text,
  toro text,
  resultado text,
  costo numeric(12,2) not null default 0,
  proxima_fecha date,
  movimiento_id text
);
create index if not exists eventos_ganado_animal_idx on public.eventos_ganado(ganado_id);
alter table public.eventos_ganado enable row level security;
drop policy if exists "eventos_ganado_auth" on public.eventos_ganado;
create policy "eventos_ganado_auth" on public.eventos_ganado for all to authenticated using (true) with check (true);
