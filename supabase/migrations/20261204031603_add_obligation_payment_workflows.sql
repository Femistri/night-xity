
create or replace function public.solicitar_pago_obligacion(
    p_obligacion_id uuid,
    p_monto numeric,
    p_clave_idempotencia uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
    v_usuario uuid := (select auth.uid());
    v_personaje_id uuid;
    v_obligacion public.obligaciones_gastos_vida%rowtype;
    v_pago_id uuid;
    v_saldo_deuda numeric(14,2);
begin
    if v_usuario is null then
        raise exception 'Debes iniciar sesión para solicitar un pago.';
    end if;
    if p_monto is null or p_monto <= 0 or round(p_monto, 2) <> p_monto then
        raise exception 'El importe debe ser positivo y tener máximo dos decimales.';
    end if;

    select personaje_id into v_personaje_id
    from public.obligaciones_gastos_vida
    where id = p_obligacion_id;
    if not found then raise exception 'La obligación no existe.'; end if;

    if not public.es_dm() and not exists (
        select 1 from public.asignaciones a
        where a.personaje_id = v_personaje_id and a.perfil_id = v_usuario
    ) then
        raise exception 'No tienes permiso para solicitar pagos de esta obligación.';
    end if;

    perform 1 from public.personajes where id = v_personaje_id for update;
    select * into v_obligacion
    from public.obligaciones_gastos_vida
    where id = p_obligacion_id
    for update;

    if v_obligacion.estado not in ('pendiente', 'mora') then
        raise exception 'La obligación no admite pagos en su estado actual.';
    end if;

    select round(
        v_obligacion.monto_base + v_obligacion.multa_mora
        + v_obligacion.cargo_reconexion + v_obligacion.nueva_cuota
        - coalesce(sum(po.monto), 0), 2
    )
    into v_saldo_deuda
    from public.pagos_obligaciones po
    where po.obligacion_id = p_obligacion_id
      and po.estado = 'aprobado';

    v_saldo_deuda := coalesce(v_saldo_deuda,
        round(v_obligacion.monto_base + v_obligacion.multa_mora
        + v_obligacion.cargo_reconexion + v_obligacion.nueva_cuota, 2));

    if v_saldo_deuda <= 0 then
        raise exception 'La obligación ya no tiene saldo pendiente.';
    end if;
    if p_monto > v_saldo_deuda then
        raise exception 'El pago solicitado supera el saldo pendiente de la obligación.';
    end if;

    insert into public.pagos_obligaciones
        (obligacion_id, monto, estado, origen, solicitado_por, clave_idempotencia)
    values
        (p_obligacion_id, round(p_monto,2), 'solicitado',
         'solicitud_jugador', v_usuario, p_clave_idempotencia)
    returning id into v_pago_id;

    return jsonb_build_object(
        'exito', true, 'estado', 'solicitado',
        'pago_id', v_pago_id, 'obligacion_id', p_obligacion_id,
        'importe', round(p_monto,2), 'saldo_pendiente', v_saldo_deuda,
        'mensaje', 'Solicitud enviada al DM. La deuda no cambia hasta su aprobación.'
    );
end;
$function$;

create or replace function public.resolver_pago_obligacion(
    p_pago_id uuid,
    p_aprobar boolean,
    p_motivo_rechazo text default null
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
    v_usuario uuid := (select auth.uid());
    v_pago public.pagos_obligaciones%rowtype;
    v_obligacion public.obligaciones_gastos_vida%rowtype;
    v_personaje_id uuid;
    v_deuda_antes numeric(14,2);
    v_deuda_despues numeric(14,2);
    v_saldo_personaje numeric(14,2);
begin
    if v_usuario is null or not public.es_dm() then
        raise exception 'Solo el DM puede aprobar o rechazar pagos.';
    end if;

    select o.personaje_id into v_personaje_id
    from public.pagos_obligaciones po
    join public.obligaciones_gastos_vida o on o.id = po.obligacion_id
    where po.id = p_pago_id;
    if not found then raise exception 'La solicitud de pago no existe.'; end if;

    perform 1 from public.personajes where id = v_personaje_id for update;

    select o.* into v_obligacion
    from public.obligaciones_gastos_vida o
    join public.pagos_obligaciones po on po.obligacion_id = o.id
    where po.id = p_pago_id
    for update of o;

    select * into v_pago
    from public.pagos_obligaciones
    where id = p_pago_id
    for update;

    if v_pago.estado <> 'solicitado' then
        raise exception 'Esta solicitud ya fue resuelta.';
    end if;

    if not p_aprobar then
        update public.pagos_obligaciones
        set estado = 'rechazado',
            revisado_por = v_usuario,
            revisado_en = now(),
            motivo_rechazo = nullif(btrim(p_motivo_rechazo), '')
        where id = p_pago_id;

        return jsonb_build_object(
            'exito', true, 'estado', 'rechazado',
            'pago_id', p_pago_id,
            'mensaje', 'La solicitud fue rechazada. La deuda no cambió.'
        );
    end if;

    if v_obligacion.estado not in ('pendiente', 'mora') then
        raise exception 'La obligación ya no admite pagos.';
    end if;

    select round(
        v_obligacion.monto_base + v_obligacion.multa_mora
        + v_obligacion.cargo_reconexion + v_obligacion.nueva_cuota
        - coalesce(sum(po.monto), 0), 2
    )
    into v_deuda_antes
    from public.pagos_obligaciones po
    where po.obligacion_id = v_obligacion.id
      and po.estado = 'aprobado';

    v_deuda_antes := coalesce(v_deuda_antes,
        round(v_obligacion.monto_base + v_obligacion.multa_mora
        + v_obligacion.cargo_reconexion + v_obligacion.nueva_cuota, 2));

    if v_pago.monto > v_deuda_antes then
        raise exception 'El importe supera el saldo pendiente actual.';
    end if;

    v_saldo_personaje := public._saldo_personaje(v_personaje_id);
    if v_saldo_personaje < v_pago.monto then
        raise exception 'El personaje no tiene saldo disponible suficiente para este pago.';
    end if;

    v_deuda_despues := round(v_deuda_antes - v_pago.monto, 2);

    update public.pagos_obligaciones
    set estado = 'aprobado',
        revisado_por = v_usuario,
        revisado_en = now(),
        pagado_en = now(),
        saldo_antes = v_deuda_antes,
        saldo_despues = v_deuda_despues
    where id = p_pago_id;

    perform public._registrar_movimiento_gasto(
        v_personaje_id, 'egreso', 'PAGO_OBLIGACION',
        v_pago.monto,
        'Pago aprobado de obligación ' || v_obligacion.gasto_id,
        v_obligacion.gasto_id, v_obligacion.id, null
    );

    if v_deuda_despues = 0 then
        update public.obligaciones_gastos_vida
        set estado = 'liquidada', liquidada_en = now()
        where id = v_obligacion.id;
    end if;

    return jsonb_build_object(
        'exito', true, 'estado', 'aprobado',
        'pago_id', p_pago_id, 'obligacion_id', v_obligacion.id,
        'importe_pagado', v_pago.monto,
        'saldo_deuda_antes', v_deuda_antes,
        'saldo_deuda_despues', v_deuda_despues,
        'saldo_personaje_despues', round(v_saldo_personaje - v_pago.monto, 2),
        'mensaje', 'Pago aplicado. El saldo de la obligación fue actualizado.'
    );
end;
$function$;

create or replace function public.registrar_pago_dm_obligacion(
    p_obligacion_id uuid,
    p_monto numeric,
    p_clave_idempotencia uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
    v_usuario uuid := (select auth.uid());
    v_personaje_id uuid;
    v_obligacion public.obligaciones_gastos_vida%rowtype;
    v_pago_id uuid;
    v_deuda_antes numeric(14,2);
    v_deuda_despues numeric(14,2);
    v_saldo_personaje numeric(14,2);
begin
    if v_usuario is null or not public.es_dm() then
        raise exception 'Solo el DM puede registrar pagos directos.';
    end if;
    if p_monto is null or p_monto <= 0 or round(p_monto, 2) <> p_monto then
        raise exception 'El importe debe ser positivo y tener máximo dos decimales.';
    end if;

    select personaje_id into v_personaje_id
    from public.obligaciones_gastos_vida
    where id = p_obligacion_id;
    if not found then raise exception 'La obligación no existe.'; end if;

    perform 1 from public.personajes where id = v_personaje_id for update;
    select * into v_obligacion
    from public.obligaciones_gastos_vida
    where id = p_obligacion_id
    for update;

    if v_obligacion.estado not in ('pendiente', 'mora') then
        raise exception 'La obligación no admite pagos en su estado actual.';
    end if;

    select round(
        v_obligacion.monto_base + v_obligacion.multa_mora
        + v_obligacion.cargo_reconexion + v_obligacion.nueva_cuota
        - coalesce(sum(po.monto), 0), 2
    )
    into v_deuda_antes
    from public.pagos_obligaciones po
    where po.obligacion_id = p_obligacion_id
      and po.estado = 'aprobado';

    v_deuda_antes := coalesce(v_deuda_antes,
        round(v_obligacion.monto_base + v_obligacion.multa_mora
        + v_obligacion.cargo_reconexion + v_obligacion.nueva_cuota, 2));

    if v_deuda_antes <= 0 then
        raise exception 'La obligación ya no tiene saldo pendiente.';
    end if;
    if p_monto > v_deuda_antes then
        raise exception 'El pago supera el saldo pendiente de la obligación.';
    end if;

    v_saldo_personaje := public._saldo_personaje(v_personaje_id);
    if v_saldo_personaje < p_monto then
        raise exception 'El personaje no tiene saldo disponible suficiente para este pago.';
    end if;

    insert into public.pagos_obligaciones
        (obligacion_id, monto, estado, origen, solicitado_por,
         revisado_por, revisado_en, pagado_en, saldo_antes, saldo_despues,
         clave_idempotencia)
    values
        (p_obligacion_id, round(p_monto,2), 'aprobado', 'registro_dm',
         v_usuario, v_usuario, now(), now(), v_deuda_antes,
         round(v_deuda_antes - p_monto,2), p_clave_idempotencia)
    returning id into v_pago_id;

    v_deuda_despues := round(v_deuda_antes - p_monto, 2);

    perform public._registrar_movimiento_gasto(
        v_personaje_id, 'egreso', 'PAGO_OBLIGACION',
        round(p_monto,2),
        'Pago directo del DM a obligación ' || v_obligacion.gasto_id,
        v_obligacion.gasto_id, v_obligacion.id, null
    );

    if v_deuda_despues = 0 then
        update public.obligaciones_gastos_vida
        set estado = 'liquidada', liquidada_en = now()
        where id = v_obligacion.id;
    end if;

    return jsonb_build_object(
        'exito', true, 'estado', 'aprobado',
        'pago_id', v_pago_id, 'obligacion_id', p_obligacion_id,
        'importe_pagado', round(p_monto,2),
        'saldo_deuda_antes', v_deuda_antes,
        'saldo_deuda_despues', v_deuda_despues,
        'saldo_personaje_despues', round(v_saldo_personaje - p_monto,2),
        'mensaje', 'Pago directo registrado por el DM.'
    );
end;
$function$;

revoke all on function public.solicitar_pago_obligacion(uuid,numeric,uuid) from public, anon;
revoke all on function public.resolver_pago_obligacion(uuid,boolean,text) from public, anon;
revoke all on function public.registrar_pago_dm_obligacion(uuid,numeric,uuid) from public, anon;

grant execute on function public.solicitar_pago_obligacion(uuid,numeric,uuid) to authenticated;
grant execute on function public.resolver_pago_obligacion(uuid,boolean,text) to authenticated;
grant execute on function public.registrar_pago_dm_obligacion(uuid,numeric,uuid) to authenticated;
