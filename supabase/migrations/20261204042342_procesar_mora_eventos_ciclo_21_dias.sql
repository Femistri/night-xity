
CREATE OR REPLACE FUNCTION public.procesar_cobros_periodicos()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
declare
    v_candidato record;
    v_personaje public.personajes%rowtype;
    v_suscripcion public.suscripciones_gastos_vida%rowtype;
    v_obligacion record;
    v_evento record;
    v_base numeric(14,2);
    v_saldo numeric(14,2);
    v_intervalo interval;
    v_obligacion_id uuid;
    v_ciclo_mora timestamptz;
    v_ultima_mora timestamptz;
    v_resultado_mora jsonb;
    v_cobrados integer := 0;
    v_obligaciones_mora integer := 0;
    v_moras_aplicadas integer := 0;
    v_moras_legacy integer := 0;
    v_revisiones_manuales integer := 0;
    v_eventos_revisados integer := 0;
begin
    for v_candidato in
        select s.id, s.personaje_id
        from public.suscripciones_gastos_vida s
        join public.catalogo_gastos_vida c on c.id = s.gasto_id
        where s.estado = 'activa'
          and s.proximo_cobro <= now()
          and (c.grupo = 'vivienda' or c.frecuencia in ('mensual','diaria','cada_6_miercoles'))
        order by s.proximo_cobro, s.id
    loop
        select * into v_personaje
        from public.personajes
        where id = v_candidato.personaje_id
        for update skip locked;

        if not found then
            continue;
        end if;

        select * into v_suscripcion
        from public.suscripciones_gastos_vida
        where id = v_candidato.id
        for update skip locked;

        if not found
           or v_suscripcion.estado <> 'activa'
           or v_suscripcion.proximo_cobro > now() then
            continue;
        end if;

        v_intervalo := public._intervalo_gasto(v_suscripcion.gasto_id);
        if v_intervalo is null then
            continue;
        end if;

        v_base := round(v_suscripcion.costo, 2);
        if v_base is null or v_base < 0 then
            raise exception 'Costo inválido en suscripción %.', v_suscripcion.id;
        end if;

        -- Primero procesa la mora acumulada de obligaciones anteriores
        -- pertenecientes a esta suscripción.
        for v_obligacion in
            select o.id, o.vence_en, o.monto_base, o.multa_mora
            from public.obligaciones_gastos_vida o
            where o.suscripcion_id = v_suscripcion.id
              and o.estado in ('pendiente','mora')
            order by o.vence_en, o.id
            for update
        loop
            select max(m.ciclo_mora_en)
            into v_ultima_mora
            from public.moras_obligaciones m
            where m.obligacion_id = v_obligacion.id;

            -- Compatibilidad con la mora antigua: el sistema anterior
            -- registraba exactamente 66% de la cuota base en el primer vencimiento.
            if v_ultima_mora is null and v_obligacion.multa_mora > 0 then
                if round(v_obligacion.monto_base * 0.66, 2) = v_obligacion.multa_mora then
                    insert into public.moras_obligaciones
                        (obligacion_id, ciclo_mora_en, saldo_base, tasa, monto_mora)
                    values
                        (v_obligacion.id, v_obligacion.vence_en,
                         round(v_obligacion.monto_base,2), 0.66,
                         round(v_obligacion.multa_mora,2))
                    on conflict (obligacion_id, ciclo_mora_en) do nothing;

                    v_ultima_mora := v_obligacion.vence_en;
                    v_moras_legacy := v_moras_legacy + 1;
                else
                    -- No adivinar el origen de una mora histórica distinta.
                    v_revisiones_manuales := v_revisiones_manuales + 1;
                    continue;
                end if;
            end if;

            v_ciclo_mora := coalesce(v_ultima_mora + v_intervalo, v_obligacion.vence_en);

            while v_ciclo_mora <= now() loop
                v_resultado_mora := public.aplicar_mora_obligacion(
                    v_obligacion.id, v_ciclo_mora
                );

                if coalesce((v_resultado_mora->>'aplicada')::boolean, false) then
                    v_moras_aplicadas := v_moras_aplicadas + 1;
                elsif v_resultado_mora->>'motivo' = 'ciclo_ya_registrado' then
                    null;
                elsif v_resultado_mora->>'motivo' = 'sin_saldo_pendiente'
                   or v_resultado_mora->>'motivo' = 'obligacion_no_abierta' then
                    exit;
                else
                    raise exception 'No se pudo procesar la mora de la obligación %: %',
                        v_obligacion.id, v_resultado_mora;
                end if;

                v_ciclo_mora := v_ciclo_mora + v_intervalo;
            end loop;

            if exists (
                select 1 from public.obligaciones_gastos_vida o
                where o.id = v_obligacion.id and o.estado = 'mora'
            ) then
                v_obligaciones_mora := v_obligaciones_mora + 1;
            end if;
        end loop;

        -- Crea el nuevo cargo del periodo. Si no hay fondos, queda en mora,
        -- pero la suscripción permanece activa y su siguiente ciclo avanza.
        insert into public.obligaciones_gastos_vida
            (personaje_id, gasto_id, suscripcion_id, origen, ciclo_vencimiento,
             vence_en, monto_base, estado)
        values
            (v_suscripcion.personaje_id, v_suscripcion.gasto_id,
             v_suscripcion.id, 'periodico', v_suscripcion.proximo_cobro,
             v_suscripcion.proximo_cobro, v_base, 'pendiente')
        on conflict (suscripcion_id, ciclo_vencimiento) where origen = 'periodico'
        do nothing
        returning id into v_obligacion_id;

        if v_obligacion_id is not null then
            v_saldo := public._saldo_personaje(v_suscripcion.personaje_id);

            if v_saldo >= v_base then
                perform public._registrar_movimiento_gasto(
                    v_suscripcion.personaje_id, 'egreso', 'COSTO_DE_VIDA', v_base,
                    'Cuota periódica: ' || v_suscripcion.gasto_id,
                    v_suscripcion.gasto_id, v_obligacion_id, null
                );

                update public.obligaciones_gastos_vida
                set estado = 'liquidada', liquidada_en = now()
                where id = v_obligacion_id;

                v_cobrados := v_cobrados + 1;
            else
                update public.obligaciones_gastos_vida
                set estado = 'mora'
                where id = v_obligacion_id;

                v_resultado_mora := public.aplicar_mora_obligacion(
                    v_obligacion_id, v_suscripcion.proximo_cobro
                );

                if coalesce((v_resultado_mora->>'aplicada')::boolean, false) then
                    v_moras_aplicadas := v_moras_aplicadas + 1;
                elsif v_resultado_mora->>'motivo' <> 'ciclo_ya_registrado' then
                    raise exception 'No se pudo aplicar la mora inicial a la obligación %: %',
                        v_obligacion_id, v_resultado_mora;
                end if;

                v_obligaciones_mora := v_obligaciones_mora + 1;
            end if;
        end if;

        -- Nunca suspende automáticamente el servicio por falta de saldo.
        -- El siguiente cobro avanza para conservar la periodicidad.
        update public.suscripciones_gastos_vida
        set proximo_cobro = v_suscripcion.proximo_cobro + v_intervalo,
            actualizado_en = now()
        where id = v_suscripcion.id
          and estado = 'activa';
    end loop;

    -- Los eventos aprobados no tienen suscripción: cada obligación
    -- sigue su propio calendario de mora de 21 días desde el vencimiento.
    for v_evento in
        select o.id, o.vence_en
        from public.obligaciones_gastos_vida o
        join public.catalogo_gastos_vida c on c.id = o.gasto_id
        where o.origen = 'aprobado'
          and c.grupo = 'evento'
          and o.estado in ('pendiente','mora')
        order by o.vence_en, o.id
        for update of o
    loop
        v_eventos_revisados := v_eventos_revisados + 1;

        select max(m.ciclo_mora_en)
        into v_ultima_mora
        from public.moras_obligaciones m
        where m.obligacion_id = v_evento.id;

        v_ciclo_mora := coalesce(
            v_ultima_mora + interval '21 days',
            v_evento.vence_en
        );

        while v_ciclo_mora <= now() loop
            v_resultado_mora := public.aplicar_mora_obligacion(
                v_evento.id, v_ciclo_mora
            );

            if coalesce((v_resultado_mora->>'aplicada')::boolean, false) then
                v_moras_aplicadas := v_moras_aplicadas + 1;
            elsif v_resultado_mora->>'motivo' = 'ciclo_ya_registrado' then
                null;
            elsif v_resultado_mora->>'motivo' = 'sin_saldo_pendiente'
               or v_resultado_mora->>'motivo' = 'obligacion_no_abierta' then
                exit;
            else
                raise exception 'No se pudo procesar la mora del evento %: %',
                    v_evento.id, v_resultado_mora;
            end if;

            v_ciclo_mora := v_ciclo_mora + interval '21 days';
        end loop;

        if exists (
            select 1 from public.obligaciones_gastos_vida o
            where o.id = v_evento.id and o.estado = 'mora'
        ) then
            v_obligaciones_mora := v_obligaciones_mora + 1;
        end if;
    end loop;

    return jsonb_build_object(
        'cobrados', v_cobrados,
        'obligaciones_en_mora', v_obligaciones_mora,
        'moras_aplicadas', v_moras_aplicadas,
        'moras_legacy_reconocidas', v_moras_legacy,
        'requieren_revision_manual', v_revisiones_manuales,
        'eventos_revisados', v_eventos_revisados,
        'suspensiones_automaticas', 0
    );
end;
$function$;
