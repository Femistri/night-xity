-- Registra un gasto variable o evento por decisión directa del Arquitecto.
-- La operación utiliza el mismo resolvedor que aprueba solicitudes existentes.
CREATE OR REPLACE FUNCTION public.registrar_cargo_directo_gasto_vida_dm(
    p_personaje_id uuid, p_gasto_id text, p_tipo text, p_importe numeric
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_usuario uuid := (SELECT auth.uid());
    v_gasto public.catalogo_gastos_vida%ROWTYPE;
    v_solicitud_id uuid;
    v_resultado jsonb;
    v_monto numeric(14,2);
BEGIN
    IF v_usuario IS NULL OR NOT public.es_dm() THEN
        RAISE EXCEPTION 'Esta operación es exclusiva del Arquitecto.';
    END IF;
    IF p_tipo NOT IN ('variable', 'evento') THEN
        RAISE EXCEPTION 'El tipo debe ser variable o evento.';
    END IF;
    SELECT * INTO v_gasto
      FROM public.catalogo_gastos_vida
     WHERE id = NULLIF(btrim(p_gasto_id), '') AND grupo = p_tipo AND activo = true;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El concepto no está activo o no corresponde al tipo seleccionado.';
    END IF;
    PERFORM 1 FROM public.personajes
     WHERE id = p_personaje_id AND archivado_en IS NULL FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Personaje no encontrado o archivado.';
    END IF;
    IF p_tipo = 'evento' THEN
        IF v_gasto.costo IS NULL OR v_gasto.costo <= 0 THEN
            RAISE EXCEPTION 'El evento no tiene un costo de catálogo válido.';
        END IF;
        IF p_importe IS DISTINCT FROM v_gasto.costo THEN
            RAISE EXCEPTION 'Los eventos directos deben usar el costo vigente del catálogo: % CORPOS.', v_gasto.costo;
        END IF;
        v_monto := round(v_gasto.costo, 2);
    ELSE
        IF p_importe IS NULL OR p_importe <= 0 OR round(p_importe, 2) <> p_importe THEN
            RAISE EXCEPTION 'El importe variable debe ser mayor que cero y tener máximo dos decimales.';
        END IF;
        v_monto := p_importe;
    END IF;
    INSERT INTO public.solicitudes_gastos_vida (
        personaje_id, gasto_id, tipo_solicitud, importe_solicitado, estado, mensaje
    ) VALUES (
        p_personaje_id, v_gasto.id, p_tipo, v_monto, 'pendiente',
        'Registro iniciado por el Arquitecto, sin solicitud previa.'
    ) RETURNING id INTO v_solicitud_id;
    v_resultado := public._resolver_solicitud_gasto(
        v_solicitud_id, p_tipo, true, v_monto,
        'Cargo directo iniciado y aprobado por el Arquitecto, sin solicitud previa.'
    );
    RETURN v_resultado || jsonb_build_object(
        'origen', 'dm_directo', 'personaje_id', p_personaje_id,
        'gasto_id', v_gasto.id, 'tipo', p_tipo
    );
END;
$function$;

REVOKE ALL ON FUNCTION public.registrar_cargo_directo_gasto_vida_dm(uuid, text, text, numeric)
    FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.registrar_cargo_directo_gasto_vida_dm(uuid, text, text, numeric)
    TO authenticated;
