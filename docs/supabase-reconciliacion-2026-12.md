# Night Xity — Reconciliación de migraciones Supabase / GitHub

**Fecha:** 9 de diciembre de 2026  
**Repositorio:** `Femistri/night-xity`  
**Rama de trabajo:** `reconciliar-migraciones-supabase-2026-12`  
**Proyecto Supabase:** `mxolzgerwrzeqcfmsxaa`

## 1. Objetivo

Conciliar el historial de migraciones registrado en Supabase con los archivos SQL disponibles en el repositorio GitHub, recuperar el código histórico cuando sea posible y documentar las diferencias sin alterar el estado actual de producción.

## 2. Alcance y seguridad

La revisión se realizó en modo de lectura.

- No se ejecutaron migraciones.
- No se modificó el esquema de producción.
- No se alteraron datos de personajes, economía u obligaciones.
- No se modificó la rama `main`.
- La rama de reconciliación se encuentra creada y parte del commit `3aac1bb2767cacf30336a5a79cb6ea904412302b`.

## 3. Diferencia encontrada

En GitHub se localizaron **18 archivos SQL** dentro de `supabase/migrations/`.

En el historial `schema_migrations` de Supabase se localizaron **27 registros**.

Por lo tanto, existen nueve registros de migración de diciembre que no cuentan con un archivo correspondiente localizado en GitHub. También existen diferencias de versión y nombre en algunas migraciones anteriores.

## 4. Migraciones registradas en Supabase

| Versión | Nombre |
|---|---|
| 20261109001732 | housing_individual_42_day_billing_cycle |
| 20261109002610 | housing_billing_next_due_from_previous_due |
| 20261109013946 | night_xity_mora_42_dias |
| 20261109021210 | player_self_registration |
| 20261109023259 | night_xity_reactivation_debt |
| 20261109162100 | integrar_existencias_productos |
| 20261109175734 | nightxity_payroll_dm |
| 20261114033434 | night_xity_player_created_characters |
| 20261119163046 | night_xity_dm_activate_living_costs |
| 20261120023527 | night_xity_dm_initial_housing |
| 20261120025906 | night_xity_emergency_services_mandatory |
| 20261120031453 | night_xity_equipment_transactions |
| 20261122171351 | night_xity_ficha_datos_manuales |
| 20261122175231 | night_xity_ficha_skills_alias_contacts_portrait |
| 20261122181120 | night_xity_group_living_cost_activation |
| 20261122181948 | night_xity_private_character_portraits |
| 20261122190449 | night_xity_dm_catalog_purchases |
| 20261122200905 | night_xity_citizen_identity_autosave |
| 20261203211219 | restrict_mora_liquidation_to_dm |
| 20261203225758 | create_moras_obligaciones_history |
| 20261203225936 | create_pagos_obligaciones_ledger |
| 20261204031603 | add_obligation_payment_workflows |
| 20261204032615 | create_apply_compound_obligation_mora |
| 20261204032750 | integrate_compound_mora_and_keep_services_active |
| 20261204033208 | ajustar_reactivacion_sin_nueva_cuota_y_con_pagos_parciales |
| 20261204042320 | eventos_crear_obligacion_21_dias |
| 20261204042342 | procesar_mora_eventos_ciclo_21_dias |

## 5. Registros sin archivo localizado en GitHub

Los siguientes nueve registros están presentes en Supabase y no se localizó su archivo SQL correspondiente en el repositorio:

- `20261203211219_restrict_mora_liquidation_to_dm`
- `20261203225758_create_moras_obligaciones_history`
- `20261203225936_create_pagos_obligaciones_ledger`
- `20261204031603_add_obligation_payment_workflows`
- `20261204032615_create_apply_compound_obligation_mora`
- `20261204032750_integrate_compound_mora_and_keep_services_active`
- `20261204033208_ajustar_reactivacion_sin_nueva_cuota_y_con_pagos_parciales`
- `20261204042320_eventos_crear_obligacion_21_dias`
- `20261204042342_procesar_mora_eventos_ciclo_21_dias`

## 6. Diferencias anteriores que requieren revisión

Se detectaron, entre otras, las siguientes discrepancias:

- GitHub contiene `20261122184018_night_xity_dm_catalog_purchases.sql`, mientras Supabase registra `20261122190449_night_xity_dm_catalog_purchases`.
- GitHub contiene `20261122193000_night_xity_citizen_identity_autosave.sql`, mientras Supabase registra `20261122200905_night_xity_citizen_identity_autosave`.
- Supabase registra versiones adicionales `20261109001732`, `20261109002610`, `20261109021210` y `20261122175231` sin archivos equivalentes localizados.
- GitHub contiene `20261104120000_add_inventory_detail_to_purchase.sql` y `20261105215839_add_living_cost_housing.sql`, que no aparecen como registros equivalentes en el historial consultado de Supabase.

Estas diferencias no deben resolverse renombrando archivos de manera automática. Primero debe identificarse el contenido SQL exacto y su correspondencia funcional.

## 7. Recuperación del estado actual de funciones

Se consultaron las definiciones actuales de funciones en PostgreSQL. Se recuperaron las siguientes:

- `solicitar_pago_obligacion`
- `resolver_pago_obligacion`
- `registrar_pago_dm_obligacion`
- `aplicar_mora_obligacion`
- `reactivar_obligacion_aprobada`
- `solicitar_gasto_evento`
- `resolver_solicitud_evento`

Estas definiciones representan el estado vivo de las funciones en Supabase al momento de la consulta. **No constituyen prueba de que sean idénticas a los scripts SQL originales que se ejecutaron para crearlas.**

### Comportamientos identificados

- Las solicitudes de pago pueden ser parciales.
- La aprobación o rechazo de solicitudes de pago corresponde al DM.
- Los pagos aprobados se registran en el historial de pagos y en los movimientos económicos.
- La obligación se marca como liquidada cuando el saldo llega a cero.
- La función de mora aplica una tasa del 66% sobre el saldo pendiente calculado.
- La reactivación no genera una nueva cuota (`nueva_cuota = 0`).
- Si el personaje no tiene saldo suficiente, la deuda permanece pendiente.
- La solicitud de eventos valida asignación del personaje y disponibilidad del evento.

## 8. Material histórico localizado

Se localizaron archivos y conversaciones anteriores con fragmentos relacionados con:

- Obligaciones de gastos de vida.
- Cálculo de mora.
- Reactivación de servicios.
- Pagos parciales.
- Interfaz de Citizen para solicitudes y pagos.
- Pruebas anteriores de liquidación de deuda.

Este material puede ayudar a reconstruir el contexto, pero no sustituye los archivos originales de migración.

## 9. Criterios para cerrar la reconciliación

1. Recuperar los scripts SQL originales cuando exista una fuente verificable.
2. No presentar definiciones actuales de PostgreSQL como migraciones históricas originales.
3. Si no se recupera el original, conservar la definición actual como snapshot documentado, claramente identificado como tal.
4. No volver a ejecutar en producción migraciones que ya figuran en `schema_migrations`.
5. Resolver las diferencias de versiones y nombres antes de incorporar archivos al historial del repositorio.
6. Verificar el contenido y el estado de cada archivo antes de preparar un commit.

## 10. Estado de cierre

| Actividad | Estado |
|---|---|
| Rama de reconciliación creada | Completo |
| Historial Supabase consultado | Completo |
| Archivos GitHub inventariados | Completo |
| Diferencias identificadas | Completo |
| Definiciones actuales de funciones consultadas | Completo |
| Nueve scripts originales recuperados | Pendiente |
| Archivos incorporados a GitHub | Pendiente |
| Verificación final de reconciliación | Pendiente |

**Conclusión:** el historial de Supabase y el repositorio GitHub no están sincronizados. La reconciliación debe continuar mediante recuperación y documentación verificable del SQL, sin alterar la base de datos de producción ni reconstruir artificialmente el historial.
