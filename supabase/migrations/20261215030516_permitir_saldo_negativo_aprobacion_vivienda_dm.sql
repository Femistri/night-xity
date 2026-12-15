-- Permite que el Arquitecto autorice cambios de vivienda aunque el cargo
-- inicial deje el saldo del personaje en negativo.
-- Conserva validaciones de autenticación, solicitud pendiente, vivienda activa,
-- historial económico y programación del siguiente cobro.

CREATE OR REPLACE FUNCTION public.resolver_solicitud_vivienda(
    p_solicitud_id uuid,
    p_aprobar boolean,
    p_mensaje text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_solicitud public.solicitudes_gastos_vida%ROWTYPE;
    v_personaje public.personajes%ROWTYPE;
    v_vivienda public.catalogo_gastos_vida%ROWTYPE;
    v_ficha jsonb;
    v_movimientos jsonb;
    v_saldo_inicial numeric;
    v_saldo_actual numeric;
    v_costo numeric;
    v_suscripcion_id uuid;
BEGIN
    IF (SELECT auth.uid()) IS NULL OR NOT public.es_dm() THEN
        RAISE EXCEPTION 'Solo el DM puede resolver solicitudes de vivienda.';
    END IF;

    SELECT *
    INTO v_solicitud
    FROM public.solicitudes_gastos_vida
    WHERE id = p_solicitud_id
    FOR UPDATE;

    IF NOT FOUND
       OR v_solicitud.tipo_solicitud <> 'cambio_vivienda'
       OR v_solicitud.estado <> 'pendiente' THEN
        RAISE EXCEPTION 'La solicitud no existe o ya fue resuelta.';
    END IF;

    IF NOT p_aprobar THEN
        UPDATE public.solicitudes_gastos_vida
        SET estado = 'rechazada',
            mensaje = COALESCE(NULLIF(p_mensaje, ''), 'Solicitud rechazada por el DM.'),
            fecha_revision = now(),
            revisado_por = (SELECT auth.uid())
        WHERE id = p_solicitud_id;

        RETURN jsonb_build_object('exito', true, 'estado', 'rechazada');
    END IF;

    SELECT *
    INTO v_vivienda
    FROM public.catalogo_gastos_vida
    WHERE id = v_solicitud.gasto_id
      AND grupo = 'vivienda'
      AND activo = true;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La vivienda solicitada ya no está disponible.';
    END IF;

    SELECT *
    INTO v_personaje
    FROM public.personajes
    WHERE id = v_solicitud.personaje_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Personaje no encontrado.';
    END IF;

    v_costo := COALESCE(
        NULLIF(v_vivienda.datos_originales ->> 'costo_por_persona', '')::numeric,
        v_vivienda.costo
    );

    IF v_costo IS NULL OR v_costo <= 0 THEN
        RAISE EXCEPTION 'El costo de la vivienda no es válido.';
    END IF;

    v_ficha := COALESCE(v_personaje.ficha, '{}'::jsonb);

    IF jsonb_typeof(v_ficha -> 'economia') IS DISTINCT FROM 'object' THEN
        v_ficha := jsonb_set(v_ficha, '{economia}', '{}'::jsonb, true);
    END IF;

    v_movimientos := COALESCE(
        v_ficha #> '{economia,movimientos}',
        '[]'::jsonb
    );

    IF jsonb_typeof(v_movimientos) <> 'array' THEN
        RAISE EXCEPTION 'El historial económico del personaje no es válido.';
    END IF;

    v_saldo_inicial :=
        COALESCE(NULLIF(v_ficha #>> '{economia,saldo_inicial}', '')::numeric, 0);

    SELECT v_saldo_inicial + COALESCE(SUM(
        CASE movimiento ->> 'tipo'
            WHEN 'ingreso' THEN COALESCE((movimiento ->> 'monto')::numeric, 0)
            WHEN 'egreso' THEN -COALESCE((movimiento ->> 'monto')::numeric, 0)
            ELSE 0
        END
    ), 0)
    INTO v_saldo_actual
    FROM jsonb_array_elements(v_movimientos) AS movimiento;

    -- La autorización del Arquitecto permite registrar el cargo aunque el saldo
    -- resulte negativo. El movimiento queda asentado en el historial económico.

    UPDATE public.suscripciones_gastos_vida
    SET estado = 'cancelada',
        actualizado_en = now()
    WHERE personaje_id = v_solicitud.personaje_id
      AND gasto_id LIKE 'VIV-%'
      AND estado = 'activa';

    INSERT INTO public.suscripciones_gastos_vida (
        personaje_id, gasto_id, costo, frecuencia, estado,
        fecha_solicitud, fecha_activacion, proximo_cobro, actualizado_en
    )
    VALUES (
        v_solicitud.personaje_id,
        v_vivienda.id,
        v_costo,
        'cada_6_miercoles',
        'activa',
        now(),
        now(),
        public.proximo_cobro_vivienda(now()),
        now()
    )
    ON CONFLICT (personaje_id, gasto_id)
    DO UPDATE SET
        costo = EXCLUDED.costo,
        frecuencia = EXCLUDED.frecuencia,
        estado = 'activa',
        fecha_solicitud = now(),
        fecha_activacion = now(),
        proximo_cobro = EXCLUDED.proximo_cobro,
        actualizado_en = now()
    RETURNING id INTO v_suscripcion_id;

    v_movimientos := v_movimientos || jsonb_build_array(
        jsonb_build_object(
            'fecha', now(),
            'tipo', 'egreso',
            'subtipo', 'COSTO_DE_VIDA',
            'monto', v_costo,
            'concepto', v_vivienda.nombre || ' — cuota por personaje',
            'catalogo_id', v_vivienda.id,
            'suscripcion_id', v_suscripcion_id,
            'quien_pago', v_personaje.nombre_clave,
            'quien_cobro', 'GASTOS DE VIDA'
        )
    );

    v_ficha := jsonb_set(
        v_ficha,
        '{economia,movimientos}',
        v_movimientos,
        true
    );

    UPDATE public.personajes
    SET ficha = v_ficha
    WHERE id = v_solicitud.personaje_id;

    UPDATE public.solicitudes_gastos_vida
    SET estado = 'aprobada',
        mensaje = COALESCE(NULLIF(p_mensaje, ''), 'Solicitud aprobada por el DM.'),
        fecha_revision = now(),
        revisado_por = (SELECT auth.uid())
    WHERE id = p_solicitud_id;

    RETURN jsonb_build_object(
        'exito', true,
        'estado', 'aprobada',
        'vivienda', v_vivienda.nombre,
        'cargo_inicial', v_costo,
        'saldo_actual', v_saldo_actual - v_costo,
        'saldo_negativo', (v_saldo_actual - v_costo) < 0,
        'proximo_cobro', public.proximo_cobro_vivienda(now())
    );
END;
$function$;

REVOKE ALL ON FUNCTION public.resolver_solicitud_vivienda(uuid, boolean, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.resolver_solicitud_vivienda(uuid, boolean, text) TO authenticated;
