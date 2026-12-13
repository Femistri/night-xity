-- Validación reforzada de identidad de Citizen.
-- No crea tablas nuevas ni modifica los catálogos existentes.
-- Conserva autorización, bloqueo de fila, actualización parcial y campos actuales.

CREATE OR REPLACE FUNCTION public.guardar_identidad_ciudadano(
    p_personaje_id uuid,
    p_identidad jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
    v_usuario uuid := auth.uid();
    v_ficha jsonb;
    v_clase text;
    v_identidad jsonb;
    v_talentos jsonb;
    v_talentos_actuales jsonb;
    v_clase_anterior text;
    v_talentos_actuales_cumplen boolean;
BEGIN
    IF v_usuario IS NULL THEN
        RAISE EXCEPTION 'Inicia sesión para guardar la ficha.';
    END IF;

    IF p_identidad IS NULL OR jsonb_typeof(p_identidad) <> 'object' THEN
        RAISE EXCEPTION 'Los datos de identidad no tienen un formato válido.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM jsonb_object_keys(p_identidad) AS campo(nombre)
        WHERE campo.nombre <> ALL (ARRAY[
            'clase', 'puntos_alma', 'trasfondo',
            'tara_sintetica', 'talentos', 'salud_mental',
            'ocupacion', 'empleador'
        ])
    ) THEN
        RAISE EXCEPTION 'La ficha contiene campos que no se pueden editar desde Citizen.';
    END IF;

    -- Clase: solo los cuatro valores oficiales.
    IF p_identidad ? 'clase' THEN
        IF jsonb_typeof(p_identidad->'clase') IS DISTINCT FROM 'string'
           OR p_identidad->>'clase' NOT IN ('Link', 'Data', 'Microchip', 'Backup') THEN
            RAISE EXCEPTION 'La clase no es válida.';
        END IF;
    END IF;

    -- Puntos de Alma: entero de 0 a 4.
    IF p_identidad ? 'puntos_alma' THEN
        IF jsonb_typeof(p_identidad->'puntos_alma') IS DISTINCT FROM 'number' THEN
            RAISE EXCEPTION 'Los puntos de Alma deben ser un número entero de 0 a 4.';
        END IF;

        IF (p_identidad->>'puntos_alma')::numeric NOT BETWEEN 0 AND 4
           OR trunc((p_identidad->>'puntos_alma')::numeric)
              <> (p_identidad->>'puntos_alma')::numeric THEN
            RAISE EXCEPTION 'Los puntos de Alma deben ser un número entero de 0 a 4.';
        END IF;
    END IF;

    -- Trasfondo.
    IF p_identidad ? 'trasfondo'
       AND jsonb_typeof(p_identidad->'trasfondo') NOT IN ('string', 'null') THEN
        RAISE EXCEPTION 'El trasfondo debe ser texto.';
    END IF;

    -- Ocupación.
    IF p_identidad ? 'ocupacion' THEN
        IF jsonb_typeof(p_identidad->'ocupacion') NOT IN ('string', 'null') THEN
            RAISE EXCEPTION 'La ocupación debe ser texto.';
        END IF;

        IF char_length(p_identidad->>'ocupacion') > 120 THEN
            RAISE EXCEPTION 'La ocupación no puede superar 120 caracteres.';
        END IF;
    END IF;

    -- Empleador.
    IF p_identidad ? 'empleador' THEN
        IF jsonb_typeof(p_identidad->'empleador') NOT IN ('string', 'null') THEN
            RAISE EXCEPTION 'El empleador debe ser texto.';
        END IF;

        IF char_length(p_identidad->>'empleador') > 120 THEN
            RAISE EXCEPTION 'El empleador no puede superar 120 caracteres.';
        END IF;
    END IF;

    -- Taras sintéticas: catálogo oficial y sin duplicados.
    IF p_identidad ? 'tara_sintetica' THEN
        IF jsonb_typeof(p_identidad->'tara_sintetica') <> 'array' THEN
            RAISE EXCEPTION 'Las taras deben enviarse como una lista.';
        END IF;

        IF EXISTS (
            SELECT 1
            FROM jsonb_array_elements(p_identidad->'tara_sintetica') AS item(valor)
            WHERE jsonb_typeof(item.valor) IS DISTINCT FROM 'string'
               OR item.valor #>> '{}' NOT IN (
                    'Falta de creatividad',
                    'Falta de empatía',
                    'Inexperiencia',
                    'Pérdida de recuerdos'
               )
        ) THEN
            RAISE EXCEPTION 'La lista contiene una tara sintética no válida.';
        END IF;

        IF (
            SELECT count(*) <> count(DISTINCT item.valor)
            FROM jsonb_array_elements(p_identidad->'tara_sintetica') AS item(valor)
        ) THEN
            RAISE EXCEPTION 'No se permiten taras sintéticas duplicadas.';
        END IF;
    END IF;

    -- Talentos: catálogo oficial, máximo cinco y sin duplicados.
    IF p_identidad ? 'talentos' THEN
        IF jsonb_typeof(p_identidad->'talentos') <> 'array' THEN
            RAISE EXCEPTION 'Los talentos deben enviarse como una lista.';
        END IF;

        IF jsonb_array_length(p_identidad->'talentos') > 5 THEN
            RAISE EXCEPTION 'Un personaje no puede tener más de cinco talentos.';
        END IF;

        IF EXISTS (
            SELECT 1
            FROM jsonb_array_elements(p_identidad->'talentos') AS item(valor)
            WHERE jsonb_typeof(item.valor) IS DISTINCT FROM 'string'
               OR item.valor #>> '{}' NOT IN (
                    'Afortunado',
                    'Ataque certero',
                    'Biomecánica',
                    'Buena reputación',
                    'Coraje',
                    'Elegante',
                    'Empatía mecánica',
                    'Ímpetu emprendedor',
                    'Lucha con X',
                    'Músculos de acero',
                    'Manitas',
                    'Mente Férrea',
                    'Pico de oro',
                    'Plugin',
                    'Red de contactos',
                    'Sentido agudo',
                    'Sexto sentido'
               )
        ) THEN
            RAISE EXCEPTION 'La lista contiene un talento no válido.';
        END IF;

        IF (
            SELECT count(*) <> count(DISTINCT item.valor)
            FROM jsonb_array_elements(p_identidad->'talentos') AS item(valor)
        ) THEN
            RAISE EXCEPTION 'No se permiten talentos duplicados.';
        END IF;
    END IF;

    -- Salud mental.
    IF p_identidad ? 'salud_mental' THEN
        IF jsonb_typeof(p_identidad->'salud_mental') <> 'object' THEN
            RAISE EXCEPTION 'Los datos de salud mental no tienen un formato válido.';
        END IF;

        IF EXISTS (
            SELECT 1
            FROM jsonb_object_keys(p_identidad->'salud_mental') AS campo(nombre)
            WHERE campo.nombre <> ALL (ARRAY['manias', 'fobias', 'adicciones'])
        ) THEN
            RAISE EXCEPTION 'La ficha contiene campos de salud mental no editables.';
        END IF;

        IF EXISTS (
            SELECT 1
            FROM jsonb_each(p_identidad->'salud_mental') AS dato(nombre, valor)
            WHERE jsonb_typeof(dato.valor) <> 'array'
        ) THEN
            RAISE EXCEPTION 'Manías, fobias y adicciones deben enviarse como listas.';
        END IF;

        -- Manías: resultados d100 enteros de 1 a 100, sin duplicados.
        IF p_identidad->'salud_mental' ? 'manias' THEN
            IF EXISTS (
                SELECT 1
                FROM jsonb_array_elements(
                    p_identidad->'salud_mental'->'manias'
                ) AS item(valor)
                WHERE CASE
                    WHEN jsonb_typeof(item.valor) = 'number' THEN
                        (item.valor::text)::numeric NOT BETWEEN 1 AND 100
                        OR trunc((item.valor::text)::numeric)
                           <> (item.valor::text)::numeric
                    ELSE true
                END
            ) THEN
                RAISE EXCEPTION 'Cada manía debe ser un resultado d100 entero de 1 a 100.';
            END IF;

            IF (
                SELECT count(*) <> count(DISTINCT item.valor)
                FROM jsonb_array_elements(
                    p_identidad->'salud_mental'->'manias'
                ) AS item(valor)
            ) THEN
                RAISE EXCEPTION 'No se permiten manías duplicadas.';
            END IF;
        END IF;

        -- Fobias: resultados d100 enteros de 1 a 100, sin duplicados.
        IF p_identidad->'salud_mental' ? 'fobias' THEN
            IF EXISTS (
                SELECT 1
                FROM jsonb_array_elements(
                    p_identidad->'salud_mental'->'fobias'
                ) AS item(valor)
                WHERE CASE
                    WHEN jsonb_typeof(item.valor) = 'number' THEN
                        (item.valor::text)::numeric NOT BETWEEN 1 AND 100
                        OR trunc((item.valor::text)::numeric)
                           <> (item.valor::text)::numeric
                    ELSE true
                END
            ) THEN
                RAISE EXCEPTION 'Cada fobia debe ser un resultado d100 entero de 1 a 100.';
            END IF;

            IF (
                SELECT count(*) <> count(DISTINCT item.valor)
                FROM jsonb_array_elements(
                    p_identidad->'salud_mental'->'fobias'
                ) AS item(valor)
            ) THEN
                RAISE EXCEPTION 'No se permiten fobias duplicadas.';
            END IF;
        END IF;

        -- Adicciones: IDs de productos activos de la categoría Drogas.
        IF p_identidad->'salud_mental' ? 'adicciones' THEN
            IF EXISTS (
                SELECT 1
                FROM jsonb_array_elements(
                    p_identidad->'salud_mental'->'adicciones'
                ) AS item(valor)
                WHERE jsonb_typeof(item.valor) IS DISTINCT FROM 'string'
            ) THEN
                RAISE EXCEPTION 'Cada adicción debe ser un identificador de producto.';
            END IF;

            IF EXISTS (
                SELECT 1
                FROM jsonb_array_elements_text(
                    p_identidad->'salud_mental'->'adicciones'
                ) AS item(id)
                WHERE NOT EXISTS (
                    SELECT 1
                    FROM public.catalogo_productos AS producto
                    WHERE producto.id = item.id
                      AND producto.categoria = 'Drogas'
                      AND producto.activo = true
                )
            ) THEN
                RAISE EXCEPTION 'La lista contiene una adicción que no corresponde a una droga activa del catálogo.';
            END IF;

            IF (
                SELECT count(*) <> count(DISTINCT item.valor)
                FROM jsonb_array_elements(
                    p_identidad->'salud_mental'->'adicciones'
                ) AS item(valor)
            ) THEN
                RAISE EXCEPTION 'No se permiten adicciones duplicadas.';
            END IF;
        END IF;
    END IF;

    -- Se conserva la autorización original: DM o personaje asignado.
    IF NOT COALESCE(public.es_dm(), false)
       AND NOT EXISTS (
           SELECT 1
           FROM public.asignaciones AS a
           WHERE a.perfil_id = v_usuario
             AND a.personaje_id = p_personaje_id
       ) THEN
        RAISE EXCEPTION 'No tienes asignado este personaje.';
    END IF;

    -- Se conserva el bloqueo de fila.
    SELECT p.ficha, p.clase
      INTO v_ficha, v_clase
      FROM public.personajes AS p
     WHERE p.id = p_personaje_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'No se encontró el personaje.';
    END IF;

    -- Conserva la clase anterior y los talentos ya almacenados.
    -- Hay personajes históricos que todavía no completan sus elecciones
    -- obligatorias; no deben quedar bloqueados al guardar otros campos.
    v_clase_anterior := v_clase;
    v_talentos_actuales :=
        COALESCE(v_ficha->'identidad'->'talentos', '[]'::jsonb);

    v_talentos_actuales_cumplen := CASE v_clase_anterior
        WHEN 'Link' THEN
            v_talentos_actuales ? 'Red de contactos'
            AND v_talentos_actuales ? 'Pico de oro'
        WHEN 'Data' THEN
            v_talentos_actuales ? 'Mente Férrea'
            AND v_talentos_actuales ? 'Plugin'
        WHEN 'Microchip' THEN
            v_talentos_actuales ? 'Biomecánica'
            AND v_talentos_actuales ? 'Manitas'
        WHEN 'Backup' THEN
            v_talentos_actuales ? 'Sexto sentido'
            AND (
                v_talentos_actuales ? 'Lucha con X'
                OR v_talentos_actuales ? 'Músculos de acero'
            )
        ELSE false
    END;

    -- Combina la identidad recibida con la existente.
    v_identidad :=
        COALESCE(v_ficha->'identidad', '{}'::jsonb) || p_identidad;

    v_clase := COALESCE(p_identidad->>'clase', v_clase);

    -- Reglas obligatorias:
    -- 1. Siempre se exigen al cambiar de clase.
    -- 2. Si el personaje ya cumplía sus requisitos, se impide perderlos.
    -- 3. Si ya existía incompleto, se permiten guardados y correcciones
    --    graduales para no bloquear a personajes históricos.
    IF v_clase IS DISTINCT FROM v_clase_anterior
       OR v_talentos_actuales_cumplen THEN
        v_talentos := COALESCE(v_identidad->'talentos', '[]'::jsonb);

        IF jsonb_typeof(v_talentos) <> 'array' THEN
            RAISE EXCEPTION 'Los talentos guardados no tienen un formato válido.';
        END IF;

        IF v_clase = 'Link' AND (
            NOT (v_talentos ? 'Red de contactos')
            OR NOT (v_talentos ? 'Pico de oro')
        ) THEN
            RAISE EXCEPTION 'La clase Link requiere Red de contactos y Pico de oro.';
        ELSIF v_clase = 'Data' AND (
            NOT (v_talentos ? 'Mente Férrea')
            OR NOT (v_talentos ? 'Plugin')
        ) THEN
            RAISE EXCEPTION 'La clase Data requiere Mente Férrea y Plugin.';
        ELSIF v_clase = 'Microchip' AND (
            NOT (v_talentos ? 'Biomecánica')
            OR NOT (v_talentos ? 'Manitas')
        ) THEN
            RAISE EXCEPTION 'La clase Microchip requiere Biomecánica y Manitas.';
        ELSIF v_clase = 'Backup' AND (
            NOT (v_talentos ? 'Sexto sentido')
            OR NOT (
                v_talentos ? 'Lucha con X'
                OR v_talentos ? 'Músculos de acero'
            )
        ) THEN
            RAISE EXCEPTION 'La clase Backup requiere Sexto sentido y uno entre Lucha con X o Músculos de acero.';
        END IF;
    END IF;

    -- Actualiza la clase y la identidad conservando los campos no enviados.
    UPDATE public.personajes AS p
       SET ficha = jsonb_set(
               COALESCE(v_ficha, '{}'::jsonb),
               '{identidad}',
               v_identidad,
               true
           ),
           clase = v_clase
     WHERE p.id = p_personaje_id;

    RETURN jsonb_build_object('exito', true);
END;
$function$;

-- Mantiene la función disponible para usuarios autenticados.
-- Restringe la ejecución pública y anónima.
REVOKE ALL ON FUNCTION public.guardar_identidad_ciudadano(uuid, jsonb)
    FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.guardar_identidad_ciudadano(uuid, jsonb)
    TO authenticated;

COMMENT ON FUNCTION public.guardar_identidad_ciudadano(uuid, jsonb) IS
    'Guarda y valida la identidad de Citizen para el DM o el jugador asignado.';
