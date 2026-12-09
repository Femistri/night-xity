
create or replace function public.reactivar_servicio_gasto(p_suscripcion_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
    v_usuario uuid := (select auth.uid());
    v_personaje_id uuid;
    v_suscripcion public.suscripciones_gastos_vida%rowtype;
    v_obligacion public.obligaciones_gastos_vida%rowtype;
    v_intervalo interval;
    v_reconexion numeric(14,2);
    v_pagado numeric(14,2);
    v_deuda numeric(14,2);
    v_saldo numeric(14,2);
begin
    if v_usuario is null or not public.es_dm() then
        raise exception 'Solo el DM puede reactivar servicios.';
    end if;

    select personaje_id into v_personaje_id
    from public.suscripciones_gastos_vida
    where id = p_suscripcion_id;

    if not found then
        raise exception 'Suscripción no encontrada.';
    end if;

    perform 1 from public.personajes
    where id = v_personaje_id
    for update;

    select * into v_suscripcion
    from public.suscripciones_gastos_vida
    where id = p_suscripcion_id
    for update;

    if v_suscripcion.estado <> 'suspendida' then
        raise exception 'Solo se puede reactivar un servicio suspendido.';
    end if;

    select * into v_obligacion
    from public.obligaciones_gastos_vida
    where suscripcion_id = p_suscripcion_id
      and estado in ('mora', 'liquidada')
    order by case when estado = 'mora' then 0 else 1 end,
             vence_en desc
    limit 1
    for update;

    if not found then
        raise exception 'No hay una obligación asociada disponible para reactivar este servicio.';
    end if;

    select coalesce(sum(po.monto), 0)::numeric(14,2)
    into v_pagado
    from public.pagos_obligaciones po
    where po.obligacion_id = v_obligacion.id
      and po.estado = 'aprobado';

    v_reconexion := coalesce(
        nullif(v_obligacion.cargo_reconexion, 0),
        round(v_suscripcion.costo * 0.66, 2)
    );

    v_deuda := round(
        v_obligacion.monto_base
        + v_obligacion.multa_mora
        + v_reconexion
        - v_pagado,
        2
    );

    if v_deuda < 0 then
        raise exception 'Los pagos registrados superan la deuda calculada. Se requiere revisión del DM.';
    end if;

    update public.obligaciones_gastos_vida
    set cargo_reconexion = v_reconexion,
        nueva_cuota = 0,
        estado = case when v_deuda > 0 then 'mora' else 'liquidada' end,
        liquidada_en = case when v_deuda = 0 then coalesce(liquidada_en, now()) else null end
    where id = v_obligacion.id;

    v_saldo := public._saldo_personaje(v_personaje_id);

    if v_saldo < v_deuda then
        return jsonb_build_object(
            'exito', false,
            'estado', 'mora',
            'deuda_pendiente', v_deuda,
            'cargo_reconexion', v_reconexion,
            'nueva_cuota', 0,
            'saldo_actual', v_saldo,
            'mensaje', 'Saldo insuficiente. La deuda permanece pendiente; no se generó una nueva cuota.'
        );
    end if;

    if v_deuda > 0 then
        perform public._registrar_movimiento_gasto(
            v_personaje_id, 'egreso', 'LIQUIDACION_OBLIGACION',
            v_deuda,
            'Liquidación del saldo pendiente para reactivar: ' || v_suscripcion.gasto_id,
            v_suscripcion.gasto_id, v_obligacion.id, v_obligacion.solicitud_id
        );
    end if;

    update public.obligaciones_gastos_vida
    set estado = 'liquidada', liquidada_en = now()
    where id = v_obligacion.id;

    v_intervalo := public._intervalo_gasto(v_suscripcion.gasto_id);

    update public.suscripciones_gastos_vida
    set estado = 'activa',
        fecha_activacion = now(),
        proximo_cobro = now() + v_intervalo,
        actualizado_en = now()
    where id = p_suscripcion_id;

    return jsonb_build_object(
        'exito', true,
        'estado', 'activa',
        'obligacion_id', v_obligacion.id,
        'deuda_liquidada', v_deuda,
        'cargo_reconexion', v_reconexion,
        'nueva_cuota', 0,
        'saldo_actual', round(v_saldo - v_deuda, 2),
        'mensaje', 'Servicio reactivado sin generar una nueva cuota.'
    );
end;
$function$;

create or replace function public.reactivar_obligacion_aprobada(p_obligacion_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
    v_usuario uuid := (select auth.uid());
    v_personaje_id uuid;
    v_obligacion public.obligaciones_gastos_vida%rowtype;
    v_suscripcion public.suscripciones_gastos_vida%rowtype;
    v_tiene_suscripcion boolean := false;
    v_intervalo interval;
    v_reconexion numeric(14,2);
    v_pagado numeric(14,2);
    v_deuda numeric(14,2);
    v_saldo numeric(14,2);
begin
    if v_usuario is null or not public.es_dm() then
        raise exception 'Solo el DM puede liquidar obligaciones aprobadas y reactivar servicios.';
    end if;

    select personaje_id into v_personaje_id
    from public.obligaciones_gastos_vida
    where id = p_obligacion_id;

    if not found then
        raise exception 'La obligación no existe.';
    end if;

    perform 1 from public.personajes
    where id = v_personaje_id
    for update;

    select * into v_obligacion
    from public.obligaciones_gastos_vida
    where id = p_obligacion_id
    for update;

    if v_obligacion.origen <> 'aprobado'
       or v_obligacion.estado not in ('mora', 'liquidada') then
        raise exception 'La obligación aprobada no está disponible para liquidación o reactivación.';
    end if;

    select * into v_suscripcion
    from public.suscripciones_gastos_vida
    where personaje_id = v_personaje_id
      and gasto_id = v_obligacion.gasto_id
    order by creado_en desc
    limit 1
    for update;

    v_tiene_suscripcion := found;

    select coalesce(sum(po.monto), 0)::numeric(14,2)
    into v_pagado
    from public.pagos_obligaciones po
    where po.obligacion_id = v_obligacion.id
      and po.estado = 'aprobado';

    if v_obligacion.cargo_reconexion > 0 then
        v_reconexion := v_obligacion.cargo_reconexion;
    elsif v_tiene_suscripcion then
        v_reconexion := round(v_suscripcion.costo * 0.66, 2);
    else
        v_reconexion := round(v_obligacion.monto_base * 0.66, 2);
    end if;

    v_deuda := round(
        v_obligacion.monto_base
        + v_obligacion.multa_mora
        + v_reconexion
        - v_pagado,
        2
    );

    if v_deuda < 0 then
        raise exception 'Los pagos registrados superan la deuda calculada. Se requiere revisión del DM.';
    end if;

    update public.obligaciones_gastos_vida
    set cargo_reconexion = v_reconexion,
        nueva_cuota = 0,
        estado = case when v_deuda > 0 then 'mora' else 'liquidada' end,
        liquidada_en = case when v_deuda = 0 then coalesce(liquidada_en, now()) else null end
    where id = v_obligacion.id;

    v_saldo := public._saldo_personaje(v_personaje_id);

    if v_saldo < v_deuda then
        return jsonb_build_object(
            'exito', false,
            'estado', 'mora',
            'deuda_pendiente', v_deuda,
            'cargo_reconexion', v_reconexion,
            'nueva_cuota', 0,
            'saldo_actual', v_saldo,
            'mensaje', 'Saldo insuficiente. La deuda permanece pendiente; no se generó una nueva cuota.'
        );
    end if;

    if v_deuda > 0 then
        perform public._registrar_movimiento_gasto(
            v_personaje_id, 'egreso', 'LIQUIDACION_OBLIGACION',
            v_deuda,
            'Liquidación del saldo de obligación aprobada: ' || v_obligacion.gasto_id,
            v_obligacion.gasto_id, v_obligacion.id, v_obligacion.solicitud_id
        );
    end if;

    update public.obligaciones_gastos_vida
    set estado = 'liquidada', liquidada_en = now()
    where id = v_obligacion.id;

    if v_tiene_suscripcion and v_suscripcion.estado = 'suspendida' then
        v_intervalo := public._intervalo_gasto(v_suscripcion.gasto_id);
        update public.suscripciones_gastos_vida
        set estado = 'activa',
            fecha_activacion = now(),
            proximo_cobro = now() + v_intervalo,
            actualizado_en = now()
        where id = v_suscripcion.id;
    end if;

    return jsonb_build_object(
        'exito', true,
        'estado', 'liquidada',
        'obligacion_id', v_obligacion.id,
        'deuda_liquidada', v_deuda,
        'cargo_reconexion', v_reconexion,
        'nueva_cuota', 0,
        'saldo_actual', round(v_saldo - v_deuda, 2),
        'servicio_reactivado', v_tiene_suscripcion and v_suscripcion.estado = 'suspendida',
        'mensaje', 'Obligación liquidada sin generar una nueva cuota.'
    );
end;
$function$;
