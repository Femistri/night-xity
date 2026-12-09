
create table public.moras_obligaciones (
    id uuid primary key default gen_random_uuid(),
    obligacion_id uuid not null
        references public.obligaciones_gastos_vida(id) on delete restrict,
    ciclo_mora_en timestamptz not null,
    saldo_base numeric(14,2) not null check (saldo_base >= 0),
    tasa numeric(5,4) not null default 0.66 check (tasa = 0.66),
    monto_mora numeric(14,2) not null check (monto_mora >= 0),
    creado_en timestamptz not null default now(),
    constraint moras_obligaciones_ciclo_unico
        unique (obligacion_id, ciclo_mora_en)
);

comment on table public.moras_obligaciones is
    'Historial de cargos de mora por obligación y ciclo. Un cargo máximo por ciclo.';
comment on column public.moras_obligaciones.saldo_base is
    'Saldo total pendiente inmediatamente antes de aplicar la mora del ciclo.';
comment on column public.moras_obligaciones.tasa is
    'Tasa de mora aprobada para Night Xity: 66%.';
comment on column public.moras_obligaciones.monto_mora is
    'Importe de mora calculado y registrado para este ciclo.';

alter table public.moras_obligaciones enable row level security;

create policy moras_obligaciones_lectura_propias_o_dm
on public.moras_obligaciones
for select
to authenticated
using (
    public.es_dm()
    or exists (
        select 1
        from public.obligaciones_gastos_vida o
        join public.asignaciones a on a.personaje_id = o.personaje_id
        where o.id = moras_obligaciones.obligacion_id
          and a.perfil_id = (select auth.uid())
    )
);

grant select on public.moras_obligaciones to authenticated;
