
ALTER TABLE public.ficha_datos_manuales
  ADD COLUMN IF NOT EXISTS alias text,
  ADD COLUMN IF NOT EXISTS contacto_01 text,
  ADD COLUMN IF NOT EXISTS contacto_02 text,
  ADD COLUMN IF NOT EXISTS contacto_03 text,
  ADD COLUMN IF NOT EXISTS contacto_04 text,
  ADD COLUMN IF NOT EXISTS retrato_path text,
  ADD COLUMN IF NOT EXISTS habilidad_corporate smallint NOT NULL DEFAULT 0 CHECK (habilidad_corporate BETWEEN 0 AND 10),
  ADD COLUMN IF NOT EXISTS habilidad_punk smallint NOT NULL DEFAULT 0 CHECK (habilidad_punk BETWEEN 0 AND 10),
  ADD COLUMN IF NOT EXISTS habilidad_cyber smallint NOT NULL DEFAULT 0 CHECK (habilidad_cyber BETWEEN 0 AND 10),
  ADD COLUMN IF NOT EXISTS habilidad_hardware smallint NOT NULL DEFAULT 0 CHECK (habilidad_hardware BETWEEN 0 AND 10),
  ADD COLUMN IF NOT EXISTS habilidad_urban smallint NOT NULL DEFAULT 0 CHECK (habilidad_urban BETWEEN 0 AND 10),
  ADD COLUMN IF NOT EXISTS habilidad_savage smallint NOT NULL DEFAULT 0 CHECK (habilidad_savage BETWEEN 0 AND 10);

COMMENT ON COLUMN public.ficha_datos_manuales.retrato_path IS
  'Ruta del archivo del retrato en Supabase Storage; el bucket queda pendiente de configurar.';
