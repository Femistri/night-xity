# Night Xity — Reconciliación de migraciones Supabase / GitHub

**Fecha de actualización:** 13 de diciembre de 2026  
**Repositorio:** `Femistri/night-xity`  
**Rama de trabajo:** `reconciliar-migraciones-supabase-2026-12`  
**Proyecto Supabase:** `mxolzgerwrzeqcfmsxaa`  
**Último commit observado:** `57b0b0797774159e5c4fabddc5a13ab0c4a0cab1`

---

## 1. Objetivo

Conciliar el historial de migraciones registrado en Supabase con los archivos SQL disponibles en GitHub, recuperar código histórico cuando exista una fuente verificable y documentar las diferencias sin alterar producción.

Este documento distingue entre:
- Migraciones registradas en Supabase.
- Archivos SQL presentes en GitHub.
- Definiciones y funcionalidades observadas en el estado vivo de PostgreSQL.
- Reconstrucciones o snapshots que no deben confundirse con scripts históricos originales.

La existencia actual de una función o columna no demuestra por sí sola qué migración la creó ni cuándo se ejecutó.

## 2. Alcance y seguridad

La revisión se realizó mediante consultas de lectura.

- No se ejecutaron migraciones durante esta revisión.
- No se modificó el esquema ni los datos de producción.
- No se modificó `main`.
- No se fusionó la rama de reconciliación.
- No se deben tratar las definiciones actuales de PostgreSQL como prueba del SQL histórico original.

## 3. Inventario y resultado general

La última comparación identificó:

- **28 versiones** registradas en `schema_migrations` de Supabase.
- **32 archivos SQL** en `supabase/migrations/`.
- **25 coincidencias exactas por versión** entre el historial y los archivos del repositorio.
- **7 archivos SQL sin una versión exacta correspondiente** en el historial consultado.
- **3 registros de Supabase sin archivo homónimo** en la rama: dos corresponden a archivos disponibles con otro prefijo de versión y uno no tiene un SQL original localizado.
- Dos pares presentan el mismo tema funcional, pero distinto prefijo de versión.

Estas cifras sustituyen los datos de la versión documental del 9 de diciembre (27 migraciones, 24 coincidencias y cinco archivos sin correspondencia). No deben mezclarse ambos cortes de auditoría.

La coincidencia por versión no equivale necesariamente a identidad byte por byte del SQL ejecutado en producción.

## 4. Migraciones registradas en Supabase

La consulta de solo lectura identificó las siguientes 28 versiones:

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
| 20261210195601 | gestionar_objetos_manuales_economia_y_categoria |

Supabase registra versión y nombre, pero `schema_migrations` no conserva necesariamente el SQL original íntegro.

## 5. Comparación entre archivos e historial

### 5.1. Diferencias de prefijo

| Versión registrada en Supabase | Archivo disponible en GitHub |
|---|---|
| `20261122190449` | `20261122184018_night_xity_dm_catalog_purchases.sql` |
| `20261122200905` | `20261122193000_night_xity_citizen_identity_autosave.sql` |

No renombrar estos archivos automáticamente. La relación debe conservarse documentada hasta que exista evidencia histórica suficiente.

### 5.2. Siete archivos sin versión exacta

1. `20261104120000_add_inventory_detail_to_purchase.sql`
2. `20261105215839_add_living_cost_housing.sql`
3. `20261122184018_night_xity_dm_catalog_purchases.sql`
4. `20261122193000_night_xity_citizen_identity_autosave.sql`
5. `20261122200000_night_xity_dm_character_management.sql`
6. `20261122210000_night_xity_player_group_living_cost_activation.sql`
7. `20261204030000_night_xity_character_visibility.sql`

Los archivos 3 y 4 corresponden a las diferencias de prefijo de la sección anterior. Los demás tampoco deben ejecutarse como migraciones pendientes por el solo hecho de no tener una versión exacta en `schema_migrations`.

## 6. Estado vivo de funcionalidades relacionadas

Estos hallazgos describen el estado vivo observado en PostgreSQL; no prueban cuál fue el SQL histórico original.

### 6.1. Detalle de inventario en compras

Archivo: `20261104120000_add_inventory_detail_to_purchase.sql`.

La funcionalidad de compras y manejo de existencias está presente y evolucionó. Se identificó la migración registrada `20261109162100_integrar_existencias_productos` y la función actual `realizar_compra_multiple(uuid,text[])`.

**Dictamen:** funcionalidad presente y evolucionada. No ejecutar el archivo anterior como pendiente ni asumir que representa la definición histórica vigente.

### 6.2. Gastos de vivienda

Archivo: `20261105215839_add_living_cost_housing.sql`.

Se identificaron `proximo_cobro_vivienda(timestamptz)`, `activar_vivienda_predeterminada`, `solicitar_cambio_vivienda`, `resolver_solicitud_vivienda` y `procesar_cobros_vivienda()`, que funciona como envoltura de `procesar_cobros_periodicos()`.

El ciclo vigente de vivienda identificado es de 42 días y el cálculo utiliza la zona horaria `America/Cancun`.

**Dictamen:** funcionalidad presente y evolucionada. No afirmar que el archivo candidato sea el SQL histórico exacto ni ejecutarlo como migración pendiente.

### 6.3. Administración de personajes por el DM

Archivo: `20261122200000_night_xity_dm_character_management.sql`.

Se identificaron `personajes.es_pnj` (predeterminado `false`), `personajes.archivado_en` (`timestamptz`) y funciones de administración, listado y gestión de personajes que incorporan controles posteriores de visibilidad.

**Dictamen:** funcionalidad presente y evolucionada. La existencia actual de sus componentes no demuestra que este archivo sea el script histórico exacto que los creó.

### 6.4. Activación de gastos de vida por grupo

Archivo: `20261122210000_night_xity_player_group_living_cost_activation.sql`.

La función `activar_costos_vida_grupo(uuid,text[],text)` existe en la base actual y su definición fue revisada frente al archivo disponible.

**Dictamen:** existe correspondencia funcional y de definición observada, pero no se localizó una versión directa equivalente en el historial. No ejecutar sin revisar dependencias y autorizar expresamente el cambio.

### 6.5. Visibilidad de personajes

Archivo: `20261204030000_night_xity_character_visibility.sql`.

Se identificaron:
- `personajes.visible_para_jugadores`, boolean, `NOT NULL`, predeterminado `true`.
- `cambiar_visibilidad_personaje_dm(uuid,boolean)`.
- `listar_personajes_dm_visibilidad()`.

El archivo disponible es una reconstrucción basada en el estado vivo de Supabase, no un SQL histórico original recuperado.

**Dictamen:** la funcionalidad existe. Sigue pendiente verificar funcionalmente que `listar_personajes_disponibles` filtre correctamente los personajes con `visible_para_jugadores = false`. No declarar cerrado el flujo hasta realizar esa prueba.

## 7. Registros sin SQL original localizado

Se identificaron tres versiones registradas sin archivo homónimo en la rama:

1. `20261122190449_night_xity_dm_catalog_purchases`.
2. `20261122200905_night_xity_citizen_identity_autosave`.
3. `20261210195601_gestionar_objetos_manuales_economia_y_categoria`.

Los dos primeros tienen archivos relacionados con prefijos distintos, descritos en la sección 5.1.

Para `20261210195601`, se buscó el path del SQL en el historial GitHub y no se localizó un commit que contuviera el archivo original.

No reconstruir un archivo y presentarlo como original. Si se conserva una definición viva, debe etiquetarse como snapshot con fecha y origen, no como migración histórica. No ejecutar una reconstrucción en producción como si fuera una migración pendiente.

## 8. Funciones y comportamientos actuales revisados

Entre las funciones actuales identificadas se encuentran:

- `activar_costos_vida_grupo`
- `activar_vivienda_predeterminada`
- `archivar_personaje_dm`
- `crear_pnj_dm`
- `gestionar_mis_personajes`
- `listar_personajes_disponibles`
- `listar_personajes_dm_gestion`
- `listar_personajes_dm_visibilidad`
- `cambiar_visibilidad_personaje_dm`
- `renombrar_personaje_no_asignado_dm`
- `resolver_solicitud_vivienda`
- `solicitar_cambio_vivienda`
- `solicitar_pago_obligacion`
- `resolver_pago_obligacion`
- `registrar_pago_dm_obligacion`
- `aplicar_mora_obligacion`
- `reactivar_obligacion_aprobada`
- `solicitar_gasto_evento`
- `resolver_solicitud_evento`

En las funciones de pagos y obligaciones se identificó que:
- Las solicitudes de pago pueden ser parciales.
- La aprobación o rechazo corresponde al DM.
- Los pagos aprobados se registran en el historial y en los movimientos económicos.
- La obligación se marca como liquidada cuando el saldo llega a cero.
- La lógica de mora revisada aplica una tasa del 66% sobre el saldo pendiente calculado.
- La reactivación revisada no genera una nueva cuota (`nueva_cuota = 0`).
- Si el personaje no tiene saldo suficiente, la deuda permanece pendiente.
- La solicitud de eventos valida la asignación del personaje y la disponibilidad del evento.

Estas observaciones describen definiciones revisadas en la base actual. No prueban que sean idénticas a los scripts SQL originales ejecutados para crearlas.

## 9. Ciclos económicos que deben conservarse

La revisión identificó ciclos diferentes que no deben homogeneizarse:

- **Vivienda:** 42 días.
- **Obligaciones periódicas y eventos:** 21 días.

La mora compuesta identificada es del 66%. Cualquier cambio en tasas, ciclos, pagos, liquidaciones o reactivaciones requiere una revisión específica de dependencias y efectos económicos. No modificar estos parámetros como parte de la reconciliación documental.

## 10. Auditoría preliminar de seguridad y políticas

La revisión identificó los siguientes puntos:

| Hallazgo | Resultado |
|---|---:|
| Tablas públicas base revisadas | 16 |
| Tablas revisadas con RLS habilitado | 16 de 16 |
| Llaves foráneas sin índices de cobertura | 14 |
| Políticas RLS con advertencias de initplan | 2 |
| Casos de políticas permisivas múltiples | 5 |
| Índices duplicados identificados | 1 |
| Protección contra contraseñas filtradas | Deshabilitada |

Estos hallazgos requieren revisión individual y no demuestran por sí solos una vulnerabilidad explotable ni constituyen una auditoría de seguridad concluida.

La revisión previa también identificó un riesgo que merece atención prioritaria: la posibilidad de escrituras directas a tablas públicas mediante la clave publicable. Deben verificarse permisos efectivos y políticas por tabla, así como las autorizaciones de las funciones que modifican personajes, inventario, economía y obligaciones.

No usar conteos anteriores de funciones `SECURITY DEFINER` como si fueran un resultado vigente y consolidado. La auditoría individual de estas funciones sigue pendiente.

## 11. Catálogo de inventario

**Estado: conciliación cerrada el 9 de diciembre de 2026.**

- El archivo JSON contiene 175 registros.
- Se identificaron 17 filas vacías, excluidas del universo de comparación.
- Supabase contiene 158 registros activos.
- Se compararon 151 registros dentro del alcance acordado, sin diferencias pendientes que requieran cambios en Supabase.
- Los casos expresamente excluidos por el usuario permanecen fuera de esta conciliación y no deben reabrirse.

La revisión se realizó contra el catálogo maestro. No se modificaron datos de Supabase ni archivos de catálogo en GitHub.

Semántica de existencias:
- `NULL` o `JSON null`: suministro ilimitado.
- Valor entero, incluido `0`: existencia finita.

No interpretar el valor cero como suministro ilimitado.

## 12. Pendientes para cerrar la reconciliación

### 12.1. Seguridad y permisos
- Revisar políticas RLS por tabla.
- Verificar permisos de lectura y escritura.
- Auditar individualmente las funciones `SECURITY DEFINER`.
- Confirmar validación de identidad y roles.
- Verificar autorizaciones del DM.
- Investigar el riesgo de escrituras directas mediante la clave publicable.
- Revisar protección de datos privados de personajes.
- Evaluar advertencias de índices, initplan, políticas permisivas múltiples e índice duplicado.
- Revisar la activación de protección contra contraseñas filtradas.

### 12.2. Visibilidad y administración de personajes
- Verificar que `listar_personajes_disponibles` excluya personajes con `visible_para_jugadores = false`.
- Probar el cambio de visibilidad desde el flujo autorizado del DM.
- Confirmar que la visibilidad no exponga personajes privados ni interfiera con personajes archivados, PNJ o personajes asignados.
- Probar creación, edición, archivo y listado desde las perspectivas de DM y jugador.

### 12.3. Integridad económica
Probar de extremo a extremo:
- Cobros automáticos.
- Gastos obligatorios y opcionales.
- Vivienda.
- Obligaciones periódicas.
- Eventos.
- Pagos parciales.
- Registro de movimientos.
- Cálculo y aplicación de mora.
- Reactivación de servicios.
- Liquidación de deudas.
- Manejo de saldo insuficiente.
- Consistencia entre saldos, historial y movimientos.

Conservar la separación entre los ciclos de vivienda de 42 días y los ciclos de obligaciones y eventos de 21 días.

### 12.4. Documentación histórica
- Recuperar SQL originales faltantes únicamente cuando exista una fuente verificable.
- Mantener identificados los snapshots reconstruidos.
- Resolver diferencias de prefijos sin renombrar archivos automáticamente.
- Actualizar README y documentación técnica una vez cerradas las auditorías.
- Registrar qué cambios se hicieron en GitHub y cuáles, en su caso, se aplicaron a Supabase.

## 13. Estado de cierre

| Actividad | Estado |
|---|---|
| Rama de reconciliación creada | Completo |
| Historial Supabase consultado | Completo |
| Archivos SQL de GitHub inventariados | Completo |
| Comparación de versiones realizada | Completo |
| Coincidencias exactas por versión identificadas | 25 |
| Archivos sin versión exacta identificados | 7 |
| Diferencias de prefijos identificadas | 2 |
| Registros sin archivo homónimo identificados | 3 |
| Funcionalidad actual relacionada con los siete archivos revisada | Completo, con verificaciones funcionales pendientes |
| Migración del 10 de diciembre identificada en el historial | Completo |
| SQL original de esa migración recuperado | No localizado |
| Catálogo de inventario | Cerrado |
| Revisión preliminar de seguridad | Completa |
| Auditoría individual de permisos y funciones | Pendiente |
| Verificación funcional del filtro de visibilidad | Pendiente |
| Auditoría económica integral | Pendiente |
| Pruebas integrales de funcionamiento | Pendiente |
| Revisión final de documentación y README | Pendiente |
| Fusión con `main` | No realizada |

## 14. Estado de la rama y estrategia de integración

Última verificación visible en GitHub:

- Repositorio: `Femistri/night-xity`.
- Rama: `reconciliar-migraciones-supabase-2026-12`.
- Último commit observado: `57b0b0797774159e5c4fabddc5a13ab0c4a0cab1`.
- GitHub muestra la rama **22 commits adelante y 24 commits detrás de `main`**.

La diferencia debe verificarse nuevamente antes de cualquier operación de integración, pues las ramas pueden avanzar.

**No fusionar la rama completa con `main` para publicar esta actualización documental.** La integración futura debe limitarse al cambio documental revisado mediante un procedimiento controlado que no arrastre los demás commits de la rama.

No realizar reset, rebase, merge general ni actualización forzada como parte de esta tarea documental.

## 15. Reglas para continuar trabajando

1. No ejecutar en producción archivos SQL ya representados en el historial o cuya funcionalidad ya exista sin revisar dependencias.
2. No reconstruir ni presentar snapshots como SQL históricos originales.
3. No modificar esquema o datos de producción durante la reconciliación documental.
4. No fusionar la rama completa con `main` para publicar únicamente este documento.
5. No modificar parámetros económicos sin pruebas y autorización específicas.
6. Verificar repositorio, rama, commit y archivo antes de cada cambio.
7. Trabajar una fase, una función o documento y un cambio a la vez; después hacer commit y verificar antes de avanzar.
8. Registrar explícitamente cualquier cambio autorizado en GitHub o Supabase.

## Conclusión general

La reconciliación de Night Xity cuenta con una comparación actualizada entre el historial de Supabase y los archivos SQL de GitHub. Se identificaron 28 versiones registradas en Supabase y 32 archivos SQL en la rama. La comparación determinó 25 coincidencias exactas por versión, siete archivos sin versión exacta, dos diferencias de prefijos y tres registros de Supabase sin archivo homónimo.

La revisión del estado vivo permitió documentar funcionalidades actuales de inventario, vivienda, administración y visibilidad de personajes, así como pagos, obligaciones, mora y eventos. Se mantiene la distinción entre las funcionalidades existentes y la evidencia histórica de su creación. El SQL original de tres registros no está disponible como archivo homónimo; en particular, el SQL original de la migración del 10 de diciembre no fue localizado.

La conciliación del catálogo de inventario está cerrada. La revisión preliminar de seguridad identificó aspectos que requieren auditoría individual. Siguen pendientes la verificación funcional de visibilidad, la auditoría económica integral y las pruebas de extremo a extremo.

**El estado actual es de reconciliación documental avanzada, no de cierre técnico total.** La siguiente fase debe concentrarse en verificar permisos y autorizaciones, probar la visibilidad de personajes y auditar los flujos económicos sin alterar producción innecesariamente.

La rama de reconciliación no debe fusionarse completa con `main`. Cuando corresponda publicar esta documentación, deberá integrarse únicamente el cambio documental mediante un procedimiento controlado.
