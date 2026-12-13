-- Night Xity
-- Corrección del límite máximo de tres personajes por jugador.
-- Serializa las operaciones por perfil para evitar condiciones de carrera.

CREATE OR REPLACE FUNCTION public.crear_personaje_jugador(
    p_nombre_jugador text,
    p_clase text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_usuario uuid := (SELECT auth.uid());
    v_rol text;
    v_nombre text := btrim(coalesce(p_nombre_jugador, ''));
    v_clase text := btrim(coalesce(p_clase, ''));
    v_asignados integer;
    v_personaje_id uuid := gen_random_uuid();
    v_clave text := 'NX-' || upper(substr(replace(v_personaje_id::text, '-', ''), 1, 12));
    v_ficha jsonb;
BEGIN
    IF v_usuario IS NULL THEN
        RAISE EXCEPTION 'Debes iniciar sesión.';
    END IF;

    -- Bloquea el perfil para serializar creación y elección.
    SELECT p.rol
      INTO v_rol
      FROM public.perfiles p
     WHERE p.id = v_usuario
     FOR UPDATE;

    IF v_rol IS DISTINCT FROM 'jugador' THEN
        RAISE EXCEPTION 'Esta función es exclusiva para jugadores.';
    END IF;

    IF v_nombre = '' OR char_length(v_nombre) > 40 THEN
        RAISE EXCEPTION 'Escribe un nombre de personaje de 1 a 40 caracteres.';
    END IF;

    IF v_clase NOT IN ('Link', 'Data', 'Microchip', 'Backup') THEN
        RAISE EXCEPTION 'Elige una de las clases disponibles.';
    END IF;

    SELECT count(*)
      INTO v_asignados
      FROM public.asignaciones a
     WHERE a.perfil_id = v_usuario;

    IF v_asignados >= 3 THEN
        RAISE EXCEPTION 'Tu cuenta ya alcanzó el máximo de tres personajes.';
    END IF;

    v_ficha := jsonb_build_object(
        'identidad', jsonb_build_object(
            'nombre_clave', v_clave,
            'nombre_jugador', v_nombre,
            'clase', v_clase,
            'trasfondo', '',
            'tara_sintetica', '[]'::jsonb,
            'puntos_alma', 4,
            'talentos', '[]'::jsonb,
            'salud_mental', jsonb_build_object(
                'manias', '[]'::jsonb,
                'fobias', '[]'::jsonb,
                'adicciones', '[]'::jsonb
            )
        ),
        'economia', jsonb_build_object(
            'saldo_inicial', 4710,
            'movimientos', '[]'::jsonb
        ),
        'inventario', jsonb_build_object(
            'implantes', '[]'::jsonb,
            'programas', '[]'::jsonb,
            'armas', '[]'::jsonb,
            'accesorios', '[]'::jsonb,
            'blindajes', '[]'::jsonb,
            'terminales', '[]'::jsonb,
            'medicare', '[]'::jsonb,
            'drogas', '[]'::jsonb,
            'vehiculos', '[]'::jsonb,
            'varios', '[]'::jsonb,
            'cotidiano', '[]'::jsonb
        )
    );

    INSERT INTO public.personajes (
        id, nombre_clave, nombre_jugador, clase, ficha
    )
    VALUES (
        v_personaje_id, v_clave, v_nombre, v_clase, v_ficha
    );

    INSERT INTO public.asignaciones (perfil_id, personaje_id)
    VALUES (v_usuario, v_personaje_id);

    RETURN v_personaje_id;
END;
$function$;


CREATE OR REPLACE FUNCTION public.gestionar_mis_personajes(
    p_accion text,
    p_personaje_id uuid
)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_usuario uuid := (SELECT auth.uid());
    v_rol text;
    v_asignados integer;
    v_es_pnj boolean;
    v_archivado_en timestamptz;
    v_visible_para_jugadores boolean;
BEGIN
    IF v_usuario IS NULL THEN
        RAISE EXCEPTION 'Debes iniciar sesión.';
    END IF;

    -- El mismo bloqueo que utiliza la función de creación.
    SELECT p.rol
      INTO v_rol
      FROM public.perfiles p
     WHERE p.id = v_usuario
     FOR UPDATE;

    IF v_rol IS DISTINCT FROM 'jugador' THEN
        RAISE EXCEPTION 'Esta función es exclusiva para jugadores.';
    END IF;

    IF p_personaje_id IS NULL THEN
        RAISE EXCEPTION 'Debes indicar un personaje.';
    END IF;

    IF p_accion = 'elegir' THEN

        SELECT count(*)
          INTO v_asignados
          FROM public.asignaciones a
         WHERE a.perfil_id = v_usuario;

        IF v_asignados >= 3 THEN
            RAISE EXCEPTION 'Tu cuenta ya alcanzó el máximo de tres personajes.';
        END IF;

        SELECT p.es_pnj, p.archivado_en, p.visible_para_jugadores
          INTO v_es_pnj, v_archivado_en, v_visible_para_jugadores
          FROM public.personajes p
         WHERE p.id = p_personaje_id
         FOR UPDATE;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'El personaje no existe.';
        END IF;

        IF v_es_pnj OR v_archivado_en IS NOT NULL OR NOT v_visible_para_jugadores THEN
            RAISE EXCEPTION 'Este personaje no está disponible para nuevas elecciones.';
        END IF;

        IF EXISTS (
            SELECT 1
              FROM public.asignaciones a
             WHERE a.personaje_id = p_personaje_id
        ) THEN
            RAISE EXCEPTION 'Este personaje ya está asignado.';
        END IF;

        INSERT INTO public.asignaciones (perfil_id, personaje_id)
        VALUES (v_usuario, p_personaje_id);

        RETURN 'Personaje elegido correctamente.';

    ELSIF p_accion = 'liberar' THEN

        DELETE FROM public.asignaciones a
         WHERE a.perfil_id = v_usuario
           AND a.personaje_id = p_personaje_id;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Ese personaje no está asignado a tu cuenta.';
        END IF;

        RETURN 'Personaje liberado correctamente.';

    ELSE
        RAISE EXCEPTION 'Acción no válida.';
    END IF;
END;
$function$;
