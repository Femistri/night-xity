
create table public.pagos_obligaciones (
    id uuid primary key default gen_random_uuid(),
    obligacion_id uuid not null
        references public.obligaciones_gastos_vida(id) on delete restrict,
    monto numeric(14,2) not null check (monto > 0),
    estado text not null default 'solicitado'
        check (estado in ('solicitado', 'aprobado', 'rechazado')),
    origen text not null
        check (origen in ('solicitud_jugador', 'registro_dm')),
    solicitado_por uuid not null
        references auth.users(id) on delete restrict,
    solicitado_en timestamptz not null default now(),
    revisado_por uuid
        references auth.users(id) on delete restrict,
    revisado_en timestamptz,
    pagado_en timestamptz,
    saldo_antes numeric(14,2),
    saldo_despues numeric(14,2),
    motivo_rechazo text,
    clave_idempotencia uuid unique,
    constraint pagos_obligaciones_revision_consistente check (
        (estado = 'solicitado'
            and revisado_por is null
            and revisado_en is null
            and pagado_en is null
            and saldo_antes is null
            and saldo_despues is null
            and motivo_rechazo is null)
        or
        (estado = 'aprobado'
            and revisado_por is not null
            and revisado_en is not null
            and pagado_en is not null
            and saldo_antes is not null
            and saldo_despues is not null
            and saldo_antes >= monto
            and saldo_despues = round(saldo_antes - monto, 2)
            and motivo_rechazo is null)
        or
        (estado = 'rechazado'
            and revisado_por is not null
            and revisado_en is not null
            and pagado_en is null
            and saldo_antes is null
            and saldo_despues is null)
    )
);

comment on table public.pagos_obligaciones is
'Registro de solicitudes y pagos autorizados aplicados a una obligación específica. Solo los registros aprobados reducen la deuda.';

comment on column public.pagos_obligaciones.monto is
'Importe solicitado o pagado, expresado con precisión de dos decimales.';

comment on column public.pagos_obligaciones.saldo_antes is
'Saldo total de la obligación inmediatamente antes de aplicar un pago aprobado.';

comment on column public.pagos_obligaciones.saldo_despues is
'Saldo total de la obligación inmediatamente después de aplicar un pago aprobado.';

alter table public.pagos_obligaciones enable row level security;

create policy pagos_obligaciones_lectura_propias_o_dm
on public.pagos_obligaciones
for select
to authenticated
using (
    public.es_dm()
    or exists (
        select 1
        from public.obligaciones_gastos_vida o
        join public.asignaciones a on a.personaje_id = o.personaje_id
        where o.id = pagos_obligaciones.obligacion_id
          and a.perfil_id = (select auth.uid())
    )
);

grant select on public.pagos_obligaciones to authenticated;
revoke insert, update, delete on public.pagos_obligaciones from anon, authenticated;
