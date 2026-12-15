-- Permite al Arquitecto retirar una ficha de la cuenta de un jugador
-- sin borrar el personaje ni su historial. Se bloquean obligaciones recurrentes
-- activas para evitar cargos o salarios sin acceso del jugador.

CREATE OR REPLACE FUNCTION public.retirar_personaje_jugador_dm(
    p_personaje_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_usuario uuid := (SELECT auth.uid());
    v_es_pnj boolean;
    v_perfil_id uuid;
BEGIN
    IF v_usuario IS NULL OR NOT COALESCE(public.es_dm(), false) THEN
        RAISE EXCEPTION 'Esta herramienta es exclusiva del Arquitecto.';
    END IF;
    IF p_personaje_id IS NULL THEN
        RAISE EXCEPTION 'Debes indicar un personaje.';
    END IF;

    SELECT p.es_pnj INTO v_es_pnj
      FROM public.personajes p
     WHERE p.id = p_personaje_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No se encontró el personaje.';
    END IF;
    IF v_es_pnj THEN
        RAISE EXCEPTION 'Los PNJ no pueden retirarse de una cuenta de jugador.';
    END IF;

    SELECT a.perfil_id INTO v_perfil_id
      FROM public.asignaciones a
     WHERE a.personaje_id = p_personaje_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Este personaje no está asignado a ninguna cuenta.';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.suscripciones_gastos_vida s
         WHERE s.personaje_id = p_personaje_id AND s.estado = 'activa'
    ) THEN
        RAISE EXCEPTION 'Cancela primero los servicios periódicos activos.';
    END IF;
    IF EXISTS (
        SELECT 1 FROM public.nominas_jugadores n
         WHERE n.personaje_id = p_personaje_id AND n.estado = 'activa'
    ) THEN
        RAISE EXCEPTION 'Cancela primero los salarios periódicos activos.';
    END IF;

    DELETE FROM public.asignaciones a
     WHERE a.personaje_id = p_personaje_id;

    RETURN jsonb_build_object(
        'exito', true,
        'retirado', true,
        'perfil_id', v_perfil_id
    );
END;
$function$;

REVOKE ALL ON FUNCTION public.retirar_personaje_jugador_dm(uuid)
    FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.retirar_personaje_jugador_dm(uuid)
    TO authenticated;
