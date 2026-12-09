
-- NIGHT XITY — SNAPSHOT DE FUNCIONES EN SUPABASE
-- Fecha de extracción: 2026-12-09
-- Proyecto Supabase: mxolzgerwrzeqcfmsxaa
-- Fuente: pg_get_functiondef() sobre el esquema public.
--
-- ADVERTENCIA:
-- Este archivo documenta definiciones VIVAS de PostgreSQL.
-- NO son los scripts originales de migración.
-- NO ejecutar este archivo en producción.
-- NO moverlo a supabase/migrations/.
-- Las funciones SECURITY DEFINER requieren auditoría independiente de
-- permisos EXECUTE, validación de identidad y controles de acceso.
--
-- Contiene siete funciones recuperadas del estado actual de la base.

-- ============================================================
-- FUNCIÓN: public.aplicar_mora_obligacion
-- ============================================================
CREATE OR REPLACE FUNCTION public.aplicar_mora_obligacion(p_obligacion_id uuid, p_ciclo_mora_en timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
    v_obligacion public.obligaciones_gastos_vida%rowtype;
    v_saldo_base numeric(14,2);
    v_monto_mora numeric(14,2);
    v_saldo_resultante numeric(14,2);
    v_mora_id uuid;
begin
    if p_obligacion_id is null or p_ciclo_mora_en is null then
        raise exception 'La obligación y el ciclo de mora son obligatorios.';
    end if;

    select *
    into v_obligacion
    from public.obligaciones_gastos_vida
    where id = p_obligacion_id
    for update;

    if not found then
        raise exception 'La obligación indicada no existe.';
    end if;

    if v_obligacion.estado not in ('pendiente', 'mora') then
        return jsonb_build_object(
            'aplicada', false,
            'motivo', 'obligacion_no_abierta',
            'estado', v_obligacion.estado
        );
    end if;

    if p_ciclo_mora_en < v_obligacion.vence_en then
        raise exception 'El ciclo de mora no puede ser anterior al vencimiento de la obligación.';
    end if;

    if p_ciclo_mora_en > now() then
        raise exception 'No se puede aplicar mora a un ciclo futuro.';
    end if;

    -- Saldo total pendiente: principal, mora acumulada, cargos y cargos
    -- de reactivación pendientes, menos pagos aprobados.
    select round(
        v_obligacion.monto_base
        + v_obligacion.multa_mora
        + v_obligacion.cargo_reconexion
        + v_obligacion.nueva_cuota
        + coalesce((
            select sum(cr.monto + cr.multa_mora)
            from public.cargos_reactivacion cr
            where cr.obligacion_id = v_obligacion.id
              and cr.estado = 'mora'
        ), 0)
        - coalesce((
            select sum(po.monto)
            from public.pagos_obligaciones po
            where po.obligacion_id = v_obligacion.id
              and po.estado = 'aprobado'
        ), 0),
        2
    )
    into v_saldo_base;

    if v_saldo_base < 0 then
        raise exception 'El saldo calculado de la obligación es negativo (%). Requiere revisión.', v_saldo_base;
    end if;

    if v_saldo_base = 0 then
        return jsonb_build_object(
            'aplicada', false,
            'motivo', 'sin_saldo_pendiente',
            'saldo_pendiente', 0.00
        );
    end if;

    v_monto_mora := round(v_saldo_base * 0.66, 2);

    insert into public.moras_obligaciones
        (obligacion_id, ciclo_mora_en, saldo_base, tasa, monto_mora)
    values
        (v_obligacion.id, p_ciclo_mora_en, v_saldo_base, 0.66, v_monto_mora)
    on conflict (obligacion_id, ciclo_mora_en) do nothing
    returning id into v_mora_id;

    if v_mora_id is null then
        return jsonb_build_object(
            'aplicada', false,
            'motivo', 'ciclo_ya_registrado',
            'obligacion_id', v_obligacion.id,
            'ciclo_mora_en', p_ciclo_mora_en
        );
    end if;

    update public.obligaciones_gastos_vida
    set multa_mora = round(multa_mora + v_monto_mora, 2),
        estado = 'mora'
    where id = v_obligacion.id;

    v_saldo_resultante := round(v_saldo_base + v_monto_mora, 2);

    return jsonb_build_object(
        'aplicada', true,
        'mora_id', v_mora_id,
        'obligacion_id', v_obligacion.id,
        'ciclo_mora_en', p_ciclo_mora_en,
        'saldo_base', v_saldo_base,
        'tasa', 0.66,
        'monto_mora', v_monto_mora,
        'saldo_resultante', v_saldo_resultante
    );
end;
$function$;

-- ============================================================
-- FUNCIÓN: public.reactivar_obligacion_aprobada
-- ============================================================
CREATE OR REPLACE FUNCTION public.reactivar_obligacion_aprobada(p_obligacion_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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

-- ============================================================
-- FUNCIÓN: public.solicitar_pago_obligacion
-- ============================================================
CREATE OR REPLACE FUNCTION public.solicitar_pago_obligacion(p_obligacion_id uuid, p_monto numeric, p_clave_idempotencia uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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

-- ============================================================
-- FUNCIÓN: public.resolver_pago_obligacion
-- ============================================================
CREATE OR REPLACE FUNCTION public.resolver_pago_obligacion(p_pago_id uuid, p_aprobar boolean, p_motivo_rechazo text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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

-- ============================================================
-- FUNCIÓN: public.registrar_pago_dm_obligacion
-- ============================================================
CREATE OR REPLACE FUNCTION public.registrar_pago_dm_obligacion(p_obligacion_id uuid, p_monto numeric, p_clave_idempotencia uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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

-- ============================================================
-- FUNCIÓN: public.solicitar_gasto_evento
-- ============================================================
CREATE OR REPLACE FUNCTION public.solicitar_gasto_evento(p_personaje_id uuid, p_evento_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
    v_usuario uuid := (select auth.uid());
    v_evento public.catalogo_gastos_vida%rowtype;
    v_solicitud_id uuid;
begin
    if v_usuario is null then
        raise exception 'Debes iniciar sesión.';
    end if;

    if not exists (
        select 1
        from public.asignaciones
        where perfil_id = v_usuario
          and personaje_id = p_personaje_id
    ) then
        raise exception 'No tienes asignado este personaje.';
    end if;

    perform 1
    from public.personajes
    where id = p_personaje_id
    for update;

    if not found then
        raise exception 'Personaje no encontrado.';
    end if;

    select *
    into v_evento
    from public.catalogo_gastos_vida
    where id = p_evento_id
      and grupo = 'evento'
      and activo = true;

    if not found then
        raise exception 'El evento no está disponible.';
    end if;

    if v_evento.costo is null or v_evento.costo < 0 then
        raise exception 'El costo del evento no es válido.';
    end if;

    if exists (
        select 1
        from public.solicitudes_gastos_vida
        where personaje_id = p_personaje_id
          and gasto_id = p_evento_id
          and tipo_solicitud = 'evento'
          and estado = 'pendiente'
    ) then
        raise exception 'Este evento ya tiene una solicitud pendiente.';
    end if;

    insert into public.solicitudes_gastos_vida (
        personaje_id,
        gasto_id,
        tipo_solicitud,
        importe_solicitado,
        mensaje
    )
    values (
        p_personaje_id,
        p_evento_id,
        'evento',
        v_evento.costo,
        'Solicitud de evento pendiente de revisión del Arquitecto.'
    )
    returning id into v_solicitud_id;

    return jsonb_build_object(
        'exito', true,
        'solicitud_id', v_solicitud_id,
        'estado', 'pendiente',
        'evento', v_evento.nombre,
        'importe', v_evento.costo
    );
end;
$function$;

-- ============================================================
-- FUNCIÓN: public.resolver_solicitud_evento
-- ============================================================
CREATE OR REPLACE FUNCTION public.resolver_solicitud_evento(p_solicitud_id uuid, p_aprobar boolean, p_mensaje text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
    SELECT public._resolver_solicitud_gasto(p_solicitud_id,'evento',p_aprobar,
        (SELECT s.importe_solicitado FROM public.solicitudes_gastos_vida s WHERE s.id=p_solicitud_id),p_mensaje);
$function$;
