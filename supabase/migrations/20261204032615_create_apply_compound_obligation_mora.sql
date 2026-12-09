
create or replace function public.aplicar_mora_obligacion(
    p_obligacion_id uuid,
    p_ciclo_mora_en timestamptz
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
    v_obligacion public.obligaciones_gastos_vida%rowtype;
    v_saldo_base numeric(14,2);
    v_monto_mora numeric(14,2);
    v_saldo_resultante numeric(14,2);
    v_mora_id uuid;
begin
    if p_obligacion_id is null or p_ciclo_mora_en is null then
        raise exception 'La obligación y el ciclo de mora son obligatorios.';
    end if;

    select *
    into v_obligacion
    from public.obligaciones_gastos_vida
    where id = p_obligacion_id
    for update;

    if not found then
        raise exception 'La obligación indicada no existe.';
    end if;

    if v_obligacion.estado not in ('pendiente', 'mora') then
        return jsonb_build_object(
            'aplicada', false,
            'motivo', 'obligacion_no_abierta',
            'estado', v_obligacion.estado
        );
    end if;

    if p_ciclo_mora_en < v_obligacion.vence_en then
        raise exception 'El ciclo de mora no puede ser anterior al vencimiento de la obligación.';
    end if;

    if p_ciclo_mora_en > now() then
        raise exception 'No se puede aplicar mora a un ciclo futuro.';
    end if;

    -- Saldo total pendiente: principal, mora acumulada, cargos y cargos
    -- de reactivación pendientes, menos pagos aprobados.
    select round(
        v_obligacion.monto_base
        + v_obligacion.multa_mora
        + v_obligacion.cargo_reconexion
        + v_obligacion.nueva_cuota
        + coalesce((
            select sum(cr.monto + cr.multa_mora)
            from public.cargos_reactivacion cr
            where cr.obligacion_id = v_obligacion.id
              and cr.estado = 'mora'
        ), 0)
        - coalesce((
            select sum(po.monto)
            from public.pagos_obligaciones po
            where po.obligacion_id = v_obligacion.id
              and po.estado = 'aprobado'
        ), 0),
        2
    )
    into v_saldo_base;

    if v_saldo_base < 0 then
        raise exception 'El saldo calculado de la obligación es negativo (%). Requiere revisión.', v_saldo_base;
    end if;

    if v_saldo_base = 0 then
        return jsonb_build_object(
            'aplicada', false,
            'motivo', 'sin_saldo_pendiente',
            'saldo_pendiente', 0.00
        );
    end if;

    v_monto_mora := round(v_saldo_base * 0.66, 2);

    insert into public.moras_obligaciones
        (obligacion_id, ciclo_mora_en, saldo_base, tasa, monto_mora)
    values
        (v_obligacion.id, p_ciclo_mora_en, v_saldo_base, 0.66, v_monto_mora)
    on conflict (obligacion_id, ciclo_mora_en) do nothing
    returning id into v_mora_id;

    if v_mora_id is null then
        return jsonb_build_object(
            'aplicada', false,
            'motivo', 'ciclo_ya_registrado',
            'obligacion_id', v_obligacion.id,
            'ciclo_mora_en', p_ciclo_mora_en
        );
    end if;

    update public.obligaciones_gastos_vida
    set multa_mora = round(multa_mora + v_monto_mora, 2),
        estado = 'mora'
    where id = v_obligacion.id;

    v_saldo_resultante := round(v_saldo_base + v_monto_mora, 2);

    return jsonb_build_object(
        'aplicada', true,
        'mora_id', v_mora_id,
        'obligacion_id', v_obligacion.id,
        'ciclo_mora_en', p_ciclo_mora_en,
        'saldo_base', v_saldo_base,
        'tasa', 0.66,
        'monto_mora', v_monto_mora,
        'saldo_resultante', v_saldo_resultante
    );
end;
$function$;

revoke all on function public.aplicar_mora_obligacion(uuid,timestamptz)
from public, anon, authenticated;

grant execute on function public.aplicar_mora_obligacion(uuid,timestamptz)
to service_role;

comment on function public.aplicar_mora_obligacion(uuid,timestamptz) is
'Aplica una sola mora del 66% sobre el saldo total pendiente de una obligación por ciclo identificado. Interna; no expuesta a jugadores.';
