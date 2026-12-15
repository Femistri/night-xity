ALTER TABLE public.suscripciones_gastos_vida
  ADD COLUMN IF NOT EXISTS cancelada_en timestamptz,
  ADD COLUMN IF NOT EXISTS cancelada_por uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS motivo_cancelacion text,
  ADD COLUMN IF NOT EXISTS origen_cancelacion text;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.suscripciones_gastos_vida'::regclass
      AND conname = 'suscripciones_gastos_vida_origen_cancelacion_check'
  ) THEN
    ALTER TABLE public.suscripciones_gastos_vida
      ADD CONSTRAINT suscripciones_gastos_vida_origen_cancelacion_check
      CHECK (origen_cancelacion IS NULL OR origen_cancelacion IN ('jugador_autorizado_dm','dm_directo'));
  END IF;
END $$;

CREATE OR REPLACE FUNCTION public.solicitar_cancelacion_gasto_vida(
  p_suscripcion_id uuid, p_mensaje text DEFAULT NULL
) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE
  v_usuario uuid := (SELECT auth.uid());
  v_suscripcion public.suscripciones_gastos_vida%ROWTYPE;
  v_solicitud_id uuid;
BEGIN
  IF v_usuario IS NULL THEN RAISE EXCEPTION 'Debes iniciar sesión.'; END IF;
  SELECT s.* INTO v_suscripcion
  FROM public.suscripciones_gastos_vida s
  JOIN public.asignaciones a ON a.personaje_id = s.personaje_id
  WHERE s.id = p_suscripcion_id AND a.perfil_id = v_usuario
  FOR UPDATE OF s;
  IF NOT FOUND THEN RAISE EXCEPTION 'No tienes asignado el personaje de esta suscripción o no existe.'; END IF;
  IF v_suscripcion.estado NOT IN ('activa','suspendida') THEN
    RAISE EXCEPTION 'Solo puedes solicitar cancelar un servicio activo o suspendido.';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.solicitudes_gastos_vida x
    WHERE x.personaje_id = v_suscripcion.personaje_id AND x.gasto_id = v_suscripcion.gasto_id
      AND x.tipo_solicitud = 'desuscripcion' AND x.estado = 'pendiente'
  ) THEN RAISE EXCEPTION 'Ya existe una solicitud pendiente para este gasto.'; END IF;
  INSERT INTO public.solicitudes_gastos_vida
    (personaje_id,gasto_id,tipo_solicitud,importe_solicitado,mensaje)
  VALUES (v_suscripcion.personaje_id,v_suscripcion.gasto_id,'desuscripcion',NULL,
    COALESCE(NULLIF(p_mensaje,''),'Solicitud de cancelación enviada por el jugador.'))
  RETURNING id INTO v_solicitud_id;
  RETURN jsonb_build_object('exito',true,'solicitud_id',v_solicitud_id,'estado','pendiente');
END;
$function$;

CREATE OR REPLACE FUNCTION public.resolver_cancelacion_gasto_vida(
  p_solicitud_id uuid, p_aprobar boolean, p_mensaje text DEFAULT NULL
) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE
  v_usuario uuid := (SELECT auth.uid());
  v_solicitud public.solicitudes_gastos_vida%ROWTYPE;
  v_suscripcion public.suscripciones_gastos_vida%ROWTYPE;
BEGIN
  IF v_usuario IS NULL OR NOT public.es_dm() THEN
    RAISE EXCEPTION 'Solo el DM puede resolver solicitudes de cancelación.';
  END IF;
  SELECT * INTO v_solicitud FROM public.solicitudes_gastos_vida
  WHERE id = p_solicitud_id FOR UPDATE;
  IF NOT FOUND OR v_solicitud.tipo_solicitud <> 'desuscripcion' OR v_solicitud.estado <> 'pendiente' THEN
    RAISE EXCEPTION 'La solicitud no existe o ya fue resuelta.';
  END IF;
  IF p_aprobar THEN
    SELECT * INTO v_suscripcion FROM public.suscripciones_gastos_vida
    WHERE personaje_id = v_solicitud.personaje_id AND gasto_id = v_solicitud.gasto_id FOR UPDATE;
    IF NOT FOUND OR v_suscripcion.estado NOT IN ('activa','suspendida') THEN
      RAISE EXCEPTION 'La suscripción ya no está activa o suspendida; no se puede cancelar desde esta solicitud.';
    END IF;
    UPDATE public.suscripciones_gastos_vida
    SET estado='cancelada', cancelada_en=now(), cancelada_por=v_usuario,
      motivo_cancelacion=COALESCE(NULLIF(p_mensaje,''),v_solicitud.mensaje),
      origen_cancelacion='jugador_autorizado_dm', proximo_cobro=NULL, actualizado_en=now()
    WHERE id=v_suscripcion.id;
  END IF;
  UPDATE public.solicitudes_gastos_vida
  SET estado=CASE WHEN p_aprobar THEN 'aprobada' ELSE 'rechazada' END,
      mensaje=COALESCE(NULLIF(p_mensaje,''),CASE WHEN p_aprobar
        THEN 'Cancelación autorizada por el DM.' ELSE 'Cancelación rechazada por el DM.' END),
      fecha_revision=now(), revisado_por=v_usuario
  WHERE id=p_solicitud_id;
  RETURN jsonb_build_object('exito',true,
    'estado',CASE WHEN p_aprobar THEN 'aprobada' ELSE 'rechazada' END,
    'suscripcion_id',CASE WHEN p_aprobar THEN v_suscripcion.id ELSE NULL END);
END;
$function$;

CREATE OR REPLACE FUNCTION public.cancelar_gasto_vida_dm(
  p_suscripcion_id uuid, p_motivo text DEFAULT NULL
) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE
  v_usuario uuid := (SELECT auth.uid());
  v_suscripcion public.suscripciones_gastos_vida%ROWTYPE;
  v_nombre text;
BEGIN
  IF v_usuario IS NULL OR NOT public.es_dm() THEN
    RAISE EXCEPTION 'Solo el DM puede cancelar directamente gastos de vida.';
  END IF;
  SELECT s.* INTO v_suscripcion FROM public.suscripciones_gastos_vida s
  WHERE s.id=p_suscripcion_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Suscripción no encontrada.'; END IF;
  IF v_suscripcion.estado NOT IN ('activa','suspendida') THEN
    RAISE EXCEPTION 'Solo se pueden cancelar suscripciones activas o suspendidas.';
  END IF;
  SELECT c.nombre INTO v_nombre FROM public.catalogo_gastos_vida c WHERE c.id=v_suscripcion.gasto_id;
  UPDATE public.suscripciones_gastos_vida
  SET estado='cancelada', cancelada_en=now(), cancelada_por=v_usuario,
      motivo_cancelacion=NULLIF(p_motivo,''), origen_cancelacion='dm_directo',
      proximo_cobro=NULL, actualizado_en=now()
  WHERE id=p_suscripcion_id;
  RETURN jsonb_build_object('exito',true,'estado','cancelada',
    'suscripcion_id',p_suscripcion_id,'gasto',v_nombre,'personaje_id',v_suscripcion.personaje_id);
END;
$function$;

REVOKE ALL ON FUNCTION public.solicitar_cancelacion_gasto_vida(uuid,text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.resolver_cancelacion_gasto_vida(uuid,boolean,text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.cancelar_gasto_vida_dm(uuid,text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.solicitar_cancelacion_gasto_vida(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.resolver_cancelacion_gasto_vida(uuid,boolean,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.cancelar_gasto_vida_dm(uuid,text) TO authenticated;
