
CREATE OR REPLACE FUNCTION public._resolver_solicitud_gasto(
    p_solicitud_id uuid,
    p_tipo text,
    p_aprobar boolean,
    p_costo numeric,
    p_mensaje text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_solicitud public.solicitudes_gastos_vida%ROWTYPE;
    v_personaje public.personajes%ROWTYPE;
    v_gasto public.catalogo_gastos_vida%ROWTYPE;
    v_saldo numeric;
    v_obligacion_id uuid;
    v_fecha_aprobacion timestamptz;
BEGIN
    IF (SELECT auth.uid()) IS NULL OR NOT public.es_dm() THEN
        RAISE EXCEPTION 'Solo el DM puede resolver solicitudes.';
    END IF;

    SELECT * INTO v_solicitud
    FROM public.solicitudes_gastos_vida
    WHERE id = p_solicitud_id
    FOR UPDATE;

    IF NOT FOUND
       OR v_solicitud.tipo_solicitud <> p_tipo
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

    SELECT * INTO v_gasto
    FROM public.catalogo_gastos_vida
    WHERE id = v_solicitud.gasto_id
      AND grupo = p_tipo
      AND (activo OR p_tipo = 'variable');

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El gasto no está disponible.';
    END IF;

    IF p_costo IS NULL OR p_costo < 0 THEN
        RAISE EXCEPTION 'El costo aprobado no es válido.';
    END IF;

    SELECT * INTO v_personaje
    FROM public.personajes
    WHERE id = v_solicitud.personaje_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Personaje no encontrado.';
    END IF;

    v_fecha_aprobacion := now();

    -- Los eventos generan una obligación independiente, sin suscripción.
    -- El primer vencimiento ocurre 21 días después de su aprobación.
    IF p_tipo = 'evento' THEN
        INSERT INTO public.obligaciones_gastos_vida
            (personaje_id, gasto_id, suscripcion_id, solicitud_id, origen,
             ciclo_vencimiento, vence_en, monto_base, estado)
        VALUES
            (v_personaje.id, v_gasto.id, NULL, v_solicitud.id, 'aprobado',
             v_fecha_aprobacion, v_fecha_aprobacion + interval '21 days',
             round(p_costo, 2), 'pendiente')
        RETURNING id INTO v_obligacion_id;
    END IF;

    -- Registrar siempre el egreso en el libro económico.
    -- Los gastos variables conservan el comportamiento anterior y no crean obligación.
    PERFORM public._registrar_movimiento_gasto(
        v_personaje.id,
        'egreso',
        CASE WHEN p_tipo = 'evento' THEN 'EVENTO' ELSE 'GASTO_VARIABLE' END,
        p_costo,
        v_gasto.nombre,
        v_gasto.id,
        v_obligacion_id,
        v_solicitud.id
    );

    UPDATE public.solicitudes_gastos_vida
    SET estado = 'aprobada',
        importe_solicitado = p_costo,
        mensaje = COALESCE(NULLIF(p_mensaje, ''), 'Solicitud aprobada por el DM.'),
        fecha_revision = v_fecha_aprobacion,
        revisado_por = (SELECT auth.uid())
    WHERE id = p_solicitud_id;

    v_saldo := public._saldo_personaje(v_personaje.id);

    RETURN jsonb_build_object(
        'exito', true,
        'estado', 'aprobada',
        'cargo', p_costo,
        'saldo_actual', v_saldo,
        'saldo_negativo', v_saldo < 0,
        'solicitud_id', v_solicitud.id,
        'obligacion_id', v_obligacion_id,
        'vence_en', CASE WHEN p_tipo = 'evento'
            THEN v_fecha_aprobacion + interval '21 days'
            ELSE NULL END
    );
END;
$function$;
