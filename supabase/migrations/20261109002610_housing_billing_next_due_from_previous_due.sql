
CREATE OR REPLACE FUNCTION public.procesar_cobros_vivienda()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_candidato record;
    v_suscripcion public.suscripciones_gastos_vida%rowtype;
    v_personaje public.personajes%rowtype;
    v_ficha jsonb;
    v_movimientos jsonb;
    v_saldo_inicial numeric;
    v_saldo_actual numeric;
    v_cobrados integer := 0;
    v_suspendidos integer := 0;
    v_ahora timestamptz := now();
BEGIN
    FOR v_candidato IN
        SELECT id, personaje_id
        FROM public.suscripciones_gastos_vida
        WHERE gasto_id LIKE 'VIV-%'
          AND estado = 'activa'
          AND proximo_cobro <= v_ahora
        ORDER BY proximo_cobro
    LOOP
        SELECT *
        INTO v_personaje
        FROM public.personajes
        WHERE id = v_candidato.personaje_id
        FOR UPDATE SKIP LOCKED;

        IF NOT FOUND THEN
            CONTINUE;
        END IF;

        SELECT *
        INTO v_suscripcion
        FROM public.suscripciones_gastos_vida
        WHERE id = v_candidato.id
        FOR UPDATE SKIP LOCKED;

        IF NOT FOUND
           OR v_suscripcion.estado <> 'activa'
           OR v_suscripcion.proximo_cobro > v_ahora THEN
            CONTINUE;
        END IF;

        v_ficha := coalesce(v_personaje.ficha, '{}'::jsonb);

        IF jsonb_typeof(v_ficha -> 'economia') IS DISTINCT FROM 'object' THEN
            v_ficha := jsonb_set(v_ficha, '{economia}', '{}'::jsonb, true);
        END IF;

        v_movimientos := coalesce(
            v_ficha #> '{economia,movimientos}',
            '[]'::jsonb
        );

        IF jsonb_typeof(v_movimientos) <> 'array' THEN
            RAISE EXCEPTION 'Historial económico inválido para personaje %.',
                v_personaje.id;
        END IF;

        v_saldo_inicial :=
            coalesce(nullif(v_ficha #>> '{economia,saldo_inicial}', '')::numeric, 0);

        SELECT v_saldo_inicial + coalesce(sum(
            CASE movimiento ->> 'tipo'
                WHEN 'ingreso' THEN coalesce((movimiento ->> 'monto')::numeric, 0)
                WHEN 'egreso' THEN -coalesce((movimiento ->> 'monto')::numeric, 0)
                ELSE 0
            END
        ), 0)
        INTO v_saldo_actual
        FROM jsonb_array_elements(v_movimientos) AS movimiento;

        IF v_saldo_actual < v_suscripcion.costo THEN
            UPDATE public.suscripciones_gastos_vida
            SET estado = 'suspendida',
                actualizado_en = now()
            WHERE id = v_suscripcion.id;

            v_suspendidos := v_suspendidos + 1;
            CONTINUE;
        END IF;

        v_movimientos := v_movimientos || jsonb_build_array(
            jsonb_build_object(
                'fecha', now(),
                'tipo', 'egreso',
                'subtipo', 'COSTO_DE_VIDA',
                'monto', v_suscripcion.costo,
                'concepto', 'Cobro periódico de vivienda',
                'catalogo_id', v_suscripcion.gasto_id,
                'suscripcion_id', v_suscripcion.id,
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
        WHERE id = v_personaje.id;

        UPDATE public.suscripciones_gastos_vida
        SET proximo_cobro = public.proximo_cobro_vivienda(v_suscripcion.proximo_cobro),
            actualizado_en = now()
        WHERE id = v_suscripcion.id;

        v_cobrados := v_cobrados + 1;
    END LOOP;

    RETURN jsonb_build_object(
        'cobrados', v_cobrados,
        'suspendidos_por_saldo', v_suspendidos
    );
END;
$function$;
