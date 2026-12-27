-- Reclasifica CogniCard y Neurodanzas como Programas.
-- Conserva los identificadores IMP existentes para no romper historiales ni referencias.
BEGIN;

UPDATE public.catalogo_productos
SET categoria = 'Programas'
WHERE id IN ('IMP-0007', 'IMP-0028', 'IMP-0029')
  AND categoria IS DISTINCT FROM 'Programas';

WITH inventarios AS (
    SELECT
        p.id,
        COALESCE(
            (SELECT jsonb_agg(e.valor ORDER BY e.orden)
             FROM jsonb_array_elements(
                 CASE
                   WHEN jsonb_typeof(p.ficha #> '{inventario,implantes}') = 'array'
                     THEN p.ficha #> '{inventario,implantes}'
                   ELSE '[]'::jsonb
                 END
             ) WITH ORDINALITY AS e(valor, orden)
             WHERE e.valor #>> '{}' NOT IN ('IMP-0007', 'IMP-0028', 'IMP-0029')),
            '[]'::jsonb
        ) AS implantes,
        COALESCE(
            (SELECT jsonb_agg(e.valor ORDER BY e.orden)
             FROM jsonb_array_elements(
                 CASE
                   WHEN jsonb_typeof(p.ficha #> '{inventario,implantes}') = 'array'
                     THEN p.ficha #> '{inventario,implantes}'
                   ELSE '[]'::jsonb
                 END
             ) WITH ORDINALITY AS e(valor, orden)
             WHERE e.valor #>> '{}' IN ('IMP-0007', 'IMP-0028', 'IMP-0029')),
            '[]'::jsonb
        ) AS programas_movidos,
        COALESCE(
            (SELECT jsonb_agg(
                CASE
                  WHEN e.valor ->> 'catalogo_id' IN ('IMP-0007', 'IMP-0028', 'IMP-0029')
                    THEN jsonb_set(e.valor, '{categoria}', '"Programas"'::jsonb, true)
                  ELSE e.valor
                END
                ORDER BY e.orden
             )
             FROM jsonb_array_elements(
                 CASE
                   WHEN jsonb_typeof(p.ficha -> 'inventario_detallado') = 'array'
                     THEN p.ficha -> 'inventario_detallado'
                   ELSE '[]'::jsonb
                 END
             ) WITH ORDINALITY AS e(valor, orden)),
            '[]'::jsonb
        ) AS inventario_detallado
    FROM public.personajes AS p
    WHERE jsonb_typeof(p.ficha -> 'inventario') = 'object'
)
UPDATE public.personajes AS p
SET ficha = jsonb_set(
    jsonb_set(
      jsonb_set(
        p.ficha,
        '{inventario,implantes}',
        inventarios.implantes,
        true
      ),
      '{inventario,programas}',
      (
        CASE
          WHEN jsonb_typeof(p.ficha #> '{inventario,programas}') = 'array'
            THEN p.ficha #> '{inventario,programas}'
          ELSE '[]'::jsonb
        END
      ) || inventarios.programas_movidos,
      true
    ),
    '{inventario_detallado}',
    inventarios.inventario_detallado,
    true
)
FROM inventarios
WHERE p.id = inventarios.id;

COMMIT;

