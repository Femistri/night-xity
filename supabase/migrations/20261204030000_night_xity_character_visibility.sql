
-- Night Xity
-- Visibilidad de personajes para nuevas elecciones.
-- Reconstrucción basada en el estado actual de Supabase.

ALTER TABLE public.personajes
ADD COLUMN IF NOT EXISTS visible_para_jugadores boolean DEFAULT true;

UPDATE public.personajes
SET visible_para_jugadores = true
WHERE visible_para_jugadores IS NULL;

ALTER TABLE public.personajes
ALTER COLUMN visible_para_jugadores SET DEFAULT true;

ALTER TABLE public.personajes
ALTER COLUMN visible_para_jugadores SET NOT NULL;


CREATE OR REPLACE FUNCTION public.cambiar_visibilidad_personaje_dm(
    p_personaje_id uuid,
    p_visible boolean
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_usuario uuid := (SELECT auth.uid());
    v_es_pnj boolean;
    v_archivado_en timestamptz;
BEGIN
    IF v_usuario IS NULL OR NOT COALESCE(public.es_dm(), false) THEN
        RAISE EXCEPTION 'Esta herramienta es exclusiva del Arquitecto.';
    END IF;

    IF p_personaje_id IS NULL OR p_visible IS NULL THEN
        RAISE EXCEPTION 'Indica el personaje y la visibilidad deseada.';
    END IF;

    SELECT p.es_pnj, p.archivado_en
    INTO v_es_pnj, v_archivado_en
    FROM public.personajes p
    WHERE p.id = p_personaje_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'No se encontró el personaje.';
    END IF;

    IF v_es_pnj THEN
        RAISE EXCEPTION 'Los PNJ no se ofrecen para elección de jugadores.';
    END IF;

    IF v_archivado_en IS NOT NULL THEN
        RAISE EXCEPTION 'La visibilidad no modifica el estado de archivado.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.asignaciones a
        WHERE a.personaje_id = p_personaje_id
    ) THEN
        RAISE EXCEPTION 'La visibilidad solo se administra para personajes no asignados.';
    END IF;

    UPDATE public.personajes p
    SET visible_para_jugadores = p_visible
    WHERE p.id = p_personaje_id;

    RETURN jsonb_build_object(
        'exito', true,
        'visible_para_jugadores', p_visible
    );
END;
$function$;


CREATE OR REPLACE FUNCTION public.listar_personajes_dm_visibilidad()
RETURNS TABLE(
    id uuid,
    nombre_clave text,
    nombre_jugador text,
    clase text,
    es_pnj boolean,
    archivado_en timestamptz,
    asignado boolean,
    visible_para_jugadores boolean
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_usuario uuid := (SELECT auth.uid());
BEGIN
    IF v_usuario IS NULL OR NOT COALESCE(public.es_dm(), false) THEN
        RAISE EXCEPTION 'Esta herramienta es exclusiva del Arquitecto.';
    END IF;

    RETURN QUERY
    SELECT
        p.id,
        p.nombre_clave,
        p.nombre_jugador,
        p.clase,
        p.es_pnj,
        p.archivado_en,
        EXISTS (
            SELECT 1
            FROM public.asignaciones a
            WHERE a.personaje_id = p.id
        ),
        p.visible_para_jugadores
    FROM public.personajes p
    ORDER BY
        (p.archivado_en IS NOT NULL),
        p.nombre_clave;
END;
$function$;


REVOKE ALL ON FUNCTION
public.cambiar_visibilidad_personaje_dm(uuid, boolean)
FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION
public.cambiar_visibilidad_personaje_dm(uuid, boolean)
TO authenticated;


REVOKE ALL ON FUNCTION
public.listar_personajes_dm_visibilidad()
FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION
public.listar_personajes_dm_visibilidad()
TO authenticated;
