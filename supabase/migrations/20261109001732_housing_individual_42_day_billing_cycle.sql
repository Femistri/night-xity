
CREATE OR REPLACE FUNCTION public.proximo_cobro_vivienda(p_desde timestamp with time zone)
RETURNS timestamp with time zone
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
    IF p_desde IS NULL THEN
        RETURN NULL;
    END IF;

    RETURN (
        (p_desde AT TIME ZONE 'America/Cancun') + INTERVAL '42 days'
    ) AT TIME ZONE 'America/Cancun';
END;
$function$;
