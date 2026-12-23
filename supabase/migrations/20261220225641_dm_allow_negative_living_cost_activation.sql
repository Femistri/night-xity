-- Night Xity — reconciliación de migración ya aplicada
-- Versión: 20261220225641
-- Fuente: definiciones vivas de Supabase y ACL consultados el 23 dic 2026.
-- Esta migración ya figura aplicada en mxolzgerwrzeqcfmsxaa.
-- Este archivo recupera la fuente versionada; NO volver a aplicarlo en producción.

CREATE OR REPLACE FUNCTION public.activar_servicio_gasto_dm(p_personaje_id uuid, p_gasto_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_usuario uuid := (SELECT auth.uid());
    v_personaje public.personajes%ROWTYPE;
    v_gasto public.catalogo_gastos_vida%ROWTYPE;
    v_existente public.suscripciones_gastos_vida%ROWTYPE;
    v_intervalo interval;
    v_costo numeric;
    v_saldo numeric;
    v_proximo_cobro timestamptz;
    v_suscripcion_id uuid;
BEGIN
    IF v_usuario IS NULL OR NOT EXISTS (
        SELECT 1 FROM public.perfiles p
        WHERE p.id = v_usuario AND p.rol = 'dm'
    ) THEN
        RAISE EXCEPTION 'Esta operación es exclusiva del Arquitecto.';
    END IF;

    SELECT * INTO v_personaje
    FROM public.personajes WHERE id = p_personaje_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Personaje no encontrado.'; END IF;

    SELECT * INTO v_gasto
    FROM public.catalogo_gastos_vida
    WHERE id = p_gasto_id AND activo = true
      AND grupo IN ('obligatorio', 'opcional')
      AND frecuencia IN ('mensual', 'diaria');
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Solo se pueden activar costos periódicos obligatorios u opcionales.';
    END IF;

    v_intervalo := public._intervalo_gasto(v_gasto.id);
    IF v_intervalo IS NULL THEN RAISE EXCEPTION 'No se pudo determinar el periodo del servicio.'; END IF;
    v_costo := v_gasto.costo;
    IF v_costo IS NULL OR v_costo <= 0 THEN RAISE EXCEPTION 'El servicio no tiene un costo válido.'; END IF;

    SELECT * INTO v_existente
    FROM public.suscripciones_gastos_vida
    WHERE personaje_id = p_personaje_id AND gasto_id = p_gasto_id
    FOR UPDATE;
    IF FOUND THEN
        IF v_existente.estado = 'activa' THEN
            RAISE EXCEPTION 'Este servicio ya está activo.';
        ELSIF v_existente.estado = 'suspendida' THEN
            RAISE EXCEPTION 'Este servicio está suspendido. Usa el flujo de reactivación para liquidar deuda y reconexión.';
        ELSE
            RAISE EXCEPTION 'Este servicio ya tiene un registro. Revisa su estado antes de volver a activarlo.';
        END IF;
    END IF;

    v_saldo := public._saldo_personaje(p_personaje_id);
    v_proximo_cobro := now() + v_intervalo;

    INSERT INTO public.suscripciones_gastos_vida (
        personaje_id, gasto_id, costo, frecuencia, estado, fecha_solicitud,
        fecha_activacion, proximo_cobro, actualizado_en, activado_por
    ) VALUES (
        p_personaje_id, p_gasto_id, v_costo, v_gasto.frecuencia, 'activa',
        now(), now(), v_proximo_cobro, now(), v_usuario
    ) RETURNING id INTO v_suscripcion_id;

    PERFORM public._registrar_movimiento_gasto(
        p_personaje_id, 'egreso', 'COSTO_DE_VIDA', v_costo,
        'Activación por Arquitecto: ' || v_gasto.nombre, p_gasto_id, NULL, NULL
    );

    RETURN jsonb_build_object(
        'exito', true, 'suscripcion_id', v_suscripcion_id,
        'gasto', v_gasto.nombre, 'cargo_inicial', v_costo,
        'saldo_actual', v_saldo - v_costo, 'proximo_cobro', v_proximo_cobro
    );
END;
$function$

CREATE OR REPLACE FUNCTION public.activar_vivienda_inicial_dm(p_personaje_id uuid, p_vivienda_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_usuario uuid := (SELECT auth.uid());
    v_personaje public.personajes%ROWTYPE;
    v_vivienda public.catalogo_gastos_vida%ROWTYPE;
    v_costo numeric;
    v_saldo numeric;
    v_suscripcion_id uuid;
    v_proximo_cobro timestamptz;
BEGIN
    IF v_usuario IS NULL OR NOT public.es_dm() THEN
        RAISE EXCEPTION 'Solo el Arquitecto puede asignar una vivienda inicial.';
    END IF;

    SELECT * INTO v_personaje
    FROM public.personajes WHERE id = p_personaje_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Personaje no encontrado.'; END IF;

    SELECT * INTO v_vivienda
    FROM public.catalogo_gastos_vida
    WHERE id = p_vivienda_id AND grupo = 'vivienda' AND activo = true;
    IF NOT FOUND THEN RAISE EXCEPTION 'La vivienda seleccionada no está disponible.'; END IF;

    IF EXISTS (
        SELECT 1 FROM public.suscripciones_gastos_vida
        WHERE personaje_id = p_personaje_id AND gasto_id LIKE 'VIV-%' AND estado = 'activa'
    ) THEN
        RAISE EXCEPTION 'Este personaje ya tiene una vivienda activa. Para mudarse, resuelve una solicitud de cambio de vivienda.';
    END IF;
    IF EXISTS (
        SELECT 1 FROM public.suscripciones_gastos_vida
        WHERE personaje_id = p_personaje_id AND gasto_id LIKE 'VIV-%' AND estado = 'suspendida'
    ) THEN
        RAISE EXCEPTION 'Hay una vivienda suspendida. Resuelve primero el saldo pendiente.';
    END IF;
    IF EXISTS (
        SELECT 1 FROM public.solicitudes_gastos_vida
        WHERE personaje_id = p_personaje_id
          AND tipo_solicitud = 'cambio_vivienda' AND estado = 'pendiente'
    ) THEN
        RAISE EXCEPTION 'Este personaje ya tiene una solicitud de vivienda pendiente. Resuélvela primero.';
    END IF;

    v_costo := COALESCE(
        NULLIF(v_vivienda.datos_originales ->> 'costo_por_persona', '')::numeric,
        v_vivienda.costo
    );
    IF v_costo IS NULL OR v_costo <= 0 THEN RAISE EXCEPTION 'El costo de la vivienda no es válido.'; END IF;

    v_saldo := public._saldo_personaje(p_personaje_id);
    v_proximo_cobro := public.proximo_cobro_vivienda(now());

    INSERT INTO public.suscripciones_gastos_vida (
        personaje_id, gasto_id, costo, frecuencia, estado, fecha_solicitud,
        fecha_activacion, proximo_cobro, actualizado_en, activado_por
    ) VALUES (
        p_personaje_id, p_vivienda_id, v_costo, 'cada_6_miercoles', 'activa',
        now(), now(), v_proximo_cobro, now(), v_usuario
    )
    ON CONFLICT (personaje_id, gasto_id)
    DO UPDATE SET
        costo = EXCLUDED.costo, frecuencia = EXCLUDED.frecuencia, estado = 'activa',
        fecha_solicitud = now(), fecha_activacion = now(),
        proximo_cobro = EXCLUDED.proximo_cobro, actualizado_en = now(),
        activado_por = EXCLUDED.activado_por
    RETURNING id INTO v_suscripcion_id;

    PERFORM public._registrar_movimiento_gasto(
        p_personaje_id, 'egreso', 'COSTO_DE_VIDA', v_costo,
        'Asignación inicial por Arquitecto: ' || v_vivienda.nombre,
        p_vivienda_id, NULL, NULL
    );

    RETURN jsonb_build_object(
        'exito', true, 'suscripcion_id', v_suscripcion_id,
        'vivienda', v_vivienda.nombre, 'cargo_inicial', v_costo,
        'saldo_actual', v_saldo - v_costo, 'proximo_cobro', v_proximo_cobro
    );
END;
$function$

REVOKE ALL ON FUNCTION public.activar_servicio_gasto_dm(uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.activar_servicio_gasto_dm(uuid, text) TO authenticated;

REVOKE ALL ON FUNCTION public.activar_vivienda_inicial_dm(uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.activar_vivienda_inicial_dm(uuid, text) TO authenticated;

