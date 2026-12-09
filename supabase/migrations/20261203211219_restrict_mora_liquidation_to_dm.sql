
DO $migration$
DECLARE
    v_name text;
    v_definition text;
    v_old text := $old$IF v_usuario IS NULL OR NOT EXISTS (
        SELECT 1 FROM public.asignaciones
        WHERE perfil_id = v_usuario AND personaje_id = v_personaje_id
    ) THEN RAISE EXCEPTION 'No tienes asignado este personaje.'; END IF;$old$;
    v_new text := $new$IF v_usuario IS NULL OR NOT public.es_dm() THEN
        RAISE EXCEPTION 'Solo el DM puede liquidar obligaciones en mora y reactivar servicios.';
    END IF;$new$;
BEGIN
    FOREACH v_name IN ARRAY ARRAY[
        'reactivar_obligacion_aprobada',
        'reactivar_servicio_gasto'
    ]
    LOOP
        SELECT pg_get_functiondef(p.oid)
          INTO v_definition
          FROM pg_proc p
          JOIN pg_namespace n ON n.oid = p.pronamespace
         WHERE n.nspname = 'public'
           AND p.proname = v_name;

        IF v_definition IS NULL THEN
            RAISE EXCEPTION 'No se encontró la función %.', v_name;
        END IF;

        IF position(v_old in v_definition) = 0 THEN
            RAISE EXCEPTION 'No se encontró el bloque de autorización esperado en %; no se aplicó el cambio.', v_name;
        END IF;

        v_definition := replace(v_definition, v_old, v_new);
        EXECUTE v_definition;
    END LOOP;
END;
$migration$;
