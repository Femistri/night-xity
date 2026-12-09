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


## 3. Inventario actual

Consulta de solo lectura realizada el 9 de diciembre de 2026:

- Supabase registra 27 versiones en `schema_migrations`.
- GitHub contiene 28 archivos SQL en `supabase/migrations/`.
- Se reincorporaron nueve archivos de diciembre correspondientes a registros existentes en Supabase.
- Se añadió un décimo archivo para documentar la funcionalidad de visibilidad de personajes.

El archivo de visibilidad es una reconstrucción basada en el estado vivo de Supabase. No constituye una migración histórica ni aparece como versión registrada en `schema_migrations`.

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


## 5. Recuperación de las nueve migraciones de diciembre

Los nueve archivos que faltaban ya están incorporados en la rama de reconciliación:

- `20261203211219_restrict_mora_liquidation_to_dm.sql`
- `20261203225758_create_moras_obligaciones_history.sql`
- `20261203225936_create_pagos_obligaciones_ledger.sql`
- `20261204031603_add_obligation_payment_workflows.sql`
- `20261204032615_create_apply_compound_obligation_mora.sql`
- `20261204032750_integrate_compound_mora_and_keep_services_active.sql`
- `20261204033208_ajustar_reactivacion_sin_nueva_cuota_y_con_pagos_parciales.sql`
- `20261204042320_eventos_crear_obligacion_21_dias.sql`
- `20261204042342_procesar_mora_eventos_ciclo_21_dias.sql`

Sus versiones y nombres corresponden a registros existentes en Supabase.

La comparación exhaustiva del contenido SQL histórico con los archivos recuperados sigue pendiente.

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
| Nueve migraciones reincorporadas | Completo |
| Reconstrucción de visibilidad documentada | Completo |
| Snapshot de funciones conservado | Completo |
| Diferencias anteriores identificadas | Completo |
| Comparación exhaustiva de SQL | Pendiente |
| Revisión de dependencias y permisos | Pendiente |
| Auditoría RLS | Pendiente |
| Auditoría económica | Pendiente |
| Pruebas integrales | Pendiente |
| Fusión con main | No realizada |


## 11. Estado de la rama

Última verificación:

- Rama: `reconciliar-migraciones-supabase-2026-12`
- Commits adelante de main: 12
- Commits detrás de main: 0
- Último commit verificado antes de esta actualización: `6b0e48378f54d1ca96bce5d628d9a22618846629`

No fusionar con main hasta completar las verificaciones pendientes.


## Conclusión general de la reconciliación

Se ha completado una primera fase de recuperación y documentación del historial de migraciones de Night Xity.

Se reincorporaron nueve archivos SQL correspondientes a versiones registradas en Supabase y se documentó, por separado, la funcionalidad de visibilidad de personajes a partir del estado actual de la base de datos.

Sin embargo, la reconciliación técnica todavía no está concluida. Persisten diferencias entre el historial de migraciones de Supabase y los archivos del repositorio GitHub. Tampoco se ha demostrado todavía la equivalencia exacta entre los scripts recuperados y el SQL histórico ejecutado en producción.

**El estado actual es de recuperación documental avanzada, con auditoría técnica pendiente.**

La siguiente fase deberá verificar la correspondencia de cada migración, revisar las diferencias de versiones, auditar permisos y políticas RLS, y comprobar la integridad de los sistemas económicos, de obligaciones, pagos y morosidad.

Hasta completar estas verificaciones, no se deberán ejecutar nuevamente las migraciones recuperadas ni fusionar la rama de reconciliación con `main`.

El objetivo final es contar con un repositorio que represente fielmente el estado de producción y permita continuar desarrollando Night Xity sin perder funcionalidades, datos ni integridad económica.
