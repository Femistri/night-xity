
-- New public sign-ups become regular players. No client-provided metadata
-- can assign elevated roles. Character discovery exposes only unassigned IDs,
-- names, and classes; assignment is still enforced by gestionar_mis_personajes.

CREATE OR REPLACE FUNCTION public.crear_perfil_jugador_nuevo()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
    INSERT INTO public.perfiles (id, rol)
    VALUES (NEW.id, 'jugador')
    ON CONFLICT (id) DO NOTHING;
    RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION public.crear_perfil_jugador_nuevo() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS crear_perfil_jugador_al_registrarse ON auth.users;
CREATE TRIGGER crear_perfil_jugador_al_registrarse
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.crear_perfil_jugador_nuevo();

CREATE OR REPLACE FUNCTION public.listar_personajes_disponibles()
RETURNS TABLE (id uuid, nombre_clave text, clase text)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_usuario uuid := (SELECT auth.uid());
    v_rol text;
    v_asignados integer;
BEGIN
    IF v_usuario IS NULL THEN
        RAISE EXCEPTION 'Debes iniciar sesión.';
    END IF;

    SELECT p.rol INTO v_rol
    FROM public.perfiles p
    WHERE p.id = v_usuario;
    IF v_rol IS DISTINCT FROM 'jugador' THEN
        RAISE EXCEPTION 'Esta función es exclusiva para jugadores.';
    END IF;

    SELECT count(*) INTO v_asignados
    FROM public.asignaciones a
    WHERE a.perfil_id = v_usuario;
    IF v_asignados >= 3 THEN
        RETURN;
    END IF;

    RETURN QUERY
    SELECT p.id, p.nombre_clave, p.clase
    FROM public.personajes p
    WHERE NOT EXISTS (
        SELECT 1 FROM public.asignaciones a
        WHERE a.personaje_id = p.id
    )
    ORDER BY p.nombre_clave;
END;
$function$;

REVOKE ALL ON FUNCTION public.listar_personajes_disponibles() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.listar_personajes_disponibles() TO authenticated;
