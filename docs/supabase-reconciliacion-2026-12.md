# Night Xity — Reconciliación de migraciones Supabase / GitHub

**Fecha de actualización:** 9 de diciembre de 2026  
**Repositorio:** `Femistri/night-xity`  
**Rama de trabajo:** `reconciliar-migraciones-supabase-2026-12`  
**Proyecto Supabase:** `mxolzgerwrzeqcfmsxaa`

## 1. Objetivo

Conciliar el historial de migraciones registrado en Supabase con los archivos SQL disponibles en el repositorio GitHub, recuperar el código histórico cuando exista una fuente verificable y documentar las diferencias sin alterar el estado actual de producción.

El objetivo es conservar la correspondencia entre el repositorio y la base de datos, evitando duplicar migraciones, perder funcionalidades o comprometer la integridad de los sistemas de personajes, inventario, economía y obligaciones.

## 2. Alcance y seguridad

La revisión se realizó en modo de lectura.

- No se ejecutaron migraciones.
- No se modificó el esquema de producción.
- No se alteraron datos de personajes, economía u obligaciones.
- No se modificó la rama `main`.
- No se fusionó la rama de reconciliación.
- Las consultas a Supabase se limitaron a revisar el historial, las estructuras, las políticas y las definiciones actuales de funciones.

La rama de reconciliación se encuentra creada y contiene los cambios documentales y de recuperación realizados hasta el último commit verificado.

## 3. Inventario actual

Última revisión del 9 de diciembre de 2026:

- Supabase registra **27 versiones** en `schema_migrations`.
- GitHub contiene **32 archivos SQL** en `supabase/migrations/`.
- Se identificaron correspondencias entre el historial de Supabase y los archivos del repositorio.
- Se detectaron archivos cuyo contenido coincide exactamente, archivos con diferencias únicamente de comentarios o espacios en blanco y archivos cuyos prefijos de versión no coinciden.
- También se identificaron cinco archivos sin una correspondencia directa en el historial consultado de Supabase.

La existencia de una función o columna en la base de datos actual no demuestra por sí misma qué migración la creó ni cuándo se ejecutó. Por eso, la revisión distingue entre historial comprobado y funcionalidad presente en el estado vivo de la base de datos.

## 4. Migraciones registradas en Supabase

La consulta de solo lectura identificó 27 versiones registradas:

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

## 5. Resultado de la comparación de archivos SQL

La comparación del contenido de los archivos de GitHub con las migraciones registradas en Supabase arrojó los siguientes resultados:

- **24 coincidencias exactas** entre contenido SQL y migraciones registradas.
- **3 archivos con diferencias únicamente de comentarios o espacios en blanco.** Las sentencias SQL comparadas coinciden.
- **2 diferencias en prefijos de versión:** el contenido corresponde funcionalmente, pero el nombre del archivo en GitHub utiliza un prefijo distinto al registrado en Supabase.
- **5 archivos sin una correspondencia directa de versión en el historial consultado.**

Las diferencias de prefijo identificadas son:

| Versión registrada en Supabase | Archivo en GitHub |
|---|---|
| `20261122190449` | `20261122184018_night_xity_dm_catalog_purchases.sql` |
| `20261122200905` | `20261122193000_night_xity_citizen_identity_autosave.sql` |

Los tres archivos con diferencias de comentarios o espacios en blanco son:

- `20261114033434_night_xity_player_created_characters.sql`
- `20261122181120_night_xity_group_living_cost_activation.sql`
- `20261122181948_night_xity_private_character_portraits.sql`

Estas diferencias no deben resolverse renombrando archivos automáticamente. Es necesario conservar la identificación de la versión registrada y documentar qué archivo representa su contenido.

## 6. Archivos sin correspondencia directa en el historial de Supabase

Se identificaron cinco archivos sin una versión equivalente localizada directamente en `schema_migrations`:

1. `20261104120000_add_inventory_detail_to_purchase.sql`
2. `20261105215839_add_living_cost_housing.sql`
3. `20261122200000_night_xity_dm_character_management.sql`
4. `20261122210000_night_xity_player_group_living_cost_activation.sql`
5. `20261204030000_night_xity_character_visibility.sql`

La revisión de las definiciones actuales de PostgreSQL permitió identificar lo siguiente:

### 6.1. Detalle de inventario en compras

Archivo: `20261104120000_add_inventory_detail_to_purchase.sql`

La lógica de compras y manejo de existencias está presente en la base de datos actual, pero fue evolucionada por migraciones posteriores.

La migración `20261109162100_integrar_existencias_productos` aparece registrada en Supabase. La función actual `realizar_compra_multiple(uuid,text[])` incluye manejo de existencias y detalles de inventario, además de validaciones posteriores.

**Conclusión:** la funcionalidad está presente y evolucionada. El archivo anterior no debe presentarse como prueba de la definición histórica actualmente ejecutada.

### 6.2. Gastos de vivienda

Archivo: `20261105215839_add_living_cost_housing.sql`

La funcionalidad de vivienda está presente en Supabase, pero evolucionó con las modificaciones posteriores del sistema de cobros.

Se identificó:

- `proximo_cobro_vivienda(timestamptz)`, que calcula el siguiente cobro considerando un ciclo de 42 días y la zona horaria `America/Cancun`.
- `procesar_cobros_vivienda()`, que actualmente funciona como envoltura de `procesar_cobros_periodicos()`.

**Conclusión:** la funcionalidad está presente en el estado actual, pero la definición original del archivo fue superada por cambios posteriores. No puede afirmarse que el archivo sea idéntico al SQL histórico ejecutado.

### 6.3. Administración de personajes por el DM

Archivo: `20261122200000_night_xity_dm_character_management.sql`

Se identificaron en el esquema actual:

- `personajes.es_pnj`, con valor predeterminado `false`.
- `personajes.archivado_en`, de tipo `timestamptz`.
- Funciones para administración de personajes por parte del DM.
- Funciones de listado y gestión que incorporan controles posteriores de visibilidad.

**Conclusión:** la funcionalidad de administración está presente y evolucionada. La existencia actual de sus componentes no demuestra por sí sola que este archivo sea el script histórico exacto que los creó.

### 6.4. Activación de gastos de vida por grupo

Archivo: `20261122210000_night_xity_player_group_living_cost_activation.sql`

La función `activar_costos_vida_grupo(uuid,text[],text)` existe en la base de datos actual. Su definición coincide con el contenido del archivo revisado.

**Conclusión:** existe correspondencia funcional y de definición actual. Sin embargo, no se localizó una versión directa equivalente en el historial consultado de migraciones.

### 6.5. Visibilidad de personajes

Archivo: `20261204030000_night_xity_character_visibility.sql`

Se identificaron en el esquema actual:

- `visible_para_jugadores`, de tipo boolean, `NOT NULL` y con valor predeterminado `true`.
- `cambiar_visibilidad_personaje_dm(uuid,boolean)`.
- `listar_personajes_dm_visibilidad()`.

Este archivo es una reconstrucción basada en el estado vivo de Supabase.

**Conclusión:** documenta funcionalidad existente, pero no representa una migración histórica original ni aparece como versión registrada en `schema_migrations`.

## 7. Funciones y estructuras actuales verificadas

Se revisaron las definiciones de funciones y estructuras en PostgreSQL.

Entre las funciones de administración y gastos de vida identificadas se encuentran:

- `activar_costos_vida_grupo`
- `activar_vivienda_predeterminada`
- `archivar_personaje_dm`
- `crear_pnj_dm`
- `gestionar_mis_personajes`
- `listar_personajes_disponibles`
- `listar_personajes_dm_gestion`
- `renombrar_personaje_no_asignado_dm`
- `resolver_solicitud_vivienda`
- `solicitar_cambio_vivienda`

También se revisaron las funciones relacionadas con pagos, obligaciones, mora y eventos:

- `solicitar_pago_obligacion`
- `resolver_pago_obligacion`
- `registrar_pago_dm_obligacion`
- `aplicar_mora_obligacion`
- `reactivar_obligacion_aprobada`
- `solicitar_gasto_evento`
- `resolver_solicitud_evento`

Estas definiciones representan el estado vivo de las funciones en Supabase al momento de la consulta. **No constituyen prueba de que sean idénticas a los scripts SQL originales que se ejecutaron para crearlas.**

### 7.1. Comportamientos identificados

En las funciones de pagos y obligaciones se identificó:

- Las solicitudes de pago pueden ser parciales.
- La aprobación o rechazo de solicitudes de pago corresponde al DM.
- Los pagos aprobados se registran en el historial de pagos y en los movimientos económicos.
- La obligación se marca como liquidada cuando el saldo llega a cero.
- La función de mora aplica una tasa del 66% sobre el saldo pendiente calculado.
- La reactivación no genera una nueva cuota (`nueva_cuota = 0`).
- Si el personaje no tiene saldo suficiente, la deuda permanece pendiente.
- La solicitud de eventos valida la asignación del personaje y la disponibilidad del evento.

### 7.2. Ciclos de cobro

Es importante conservar la distinción entre los ciclos identificados:

- **Vivienda:** ciclo de 42 días.
- **Obligaciones periódicas y eventos:** ciclo de 21 días, según las migraciones correspondientes.

Estos ciclos no deben homogeneizarse ni modificarse durante la reconciliación sin una revisión específica de sus dependencias y efectos económicos.

## 8. Auditoría preliminar de seguridad y políticas

Se realizaron consultas de solo lectura sobre las estructuras y políticas de seguridad de Supabase.

Resultados identificados:

| Elemento | Resultado |
|---|---:|
| Funciones públicas | 50 |
| Funciones `SECURITY DEFINER` | 48 |
| Tablas públicas base revisadas | 16 |
| Tablas con RLS habilitado | 16 de 16 |
| Políticas RLS identificadas | 24 |
| Advertencias de seguridad relacionadas con `SECURITY DEFINER` | 36 |
| Protección contra contraseñas filtradas | Deshabilitada |

Las advertencias de `SECURITY DEFINER` son señales que requieren revisión individual. No demuestran por sí solas que todas las funciones sean vulnerables.

La protección contra contraseñas filtradas aparece deshabilitada y deberá revisarse en la configuración de autenticación.

**Esta revisión es preliminar y no equivale a una auditoría de seguridad concluida.**

Debe revisarse especialmente la posibilidad de escrituras directas a tablas públicas mediante la clave publicable, así como la autorización efectiva de las funciones que modifican personajes, inventario, economía y obligaciones.

## 9. Criterios para cerrar la reconciliación

1. Conservar el historial de versiones registrado en Supabase como referencia del estado de producción.
2. Recuperar los scripts SQL originales cuando exista una fuente verificable.
3. No presentar definiciones actuales de PostgreSQL como migraciones históricas originales.
4. Cuando no se recupere el original, conservar la definición actual como snapshot documentado y claramente identificado.
5. Resolver las diferencias de versiones y nombres sin renombrar archivos automáticamente.
6. Verificar dependencias entre migraciones antes de preparar cambios.
7. Revisar permisos, políticas RLS y funciones `SECURITY DEFINER`.
8. Auditar la integridad de los sistemas económicos, inventario, pagos, obligaciones y morosidad.
9. Realizar pruebas integrales antes de considerar terminada la reconciliación.
10. No volver a ejecutar en producción migraciones que ya figuran en `schema_migrations`.
11. No fusionar la rama con `main` hasta completar las verificaciones pendientes.

## 10. Estado de cierre

| Actividad | Estado |
|---|---|
| Rama de reconciliación creada | Completo |
| Historial Supabase consultado | Completo |
| Archivos GitHub inventariados | Completo |
| Comparación de contenido SQL realizada | Completo, con diferencias documentadas |
| Coincidencias exactas identificadas | 24 |
| Diferencias de comentarios y espacios identificadas | 3 |
| Diferencias de prefijos de versión identificadas | 2 |
| Archivos sin correspondencia directa identificados | 5 |
| Funcionalidad actual de los cinco archivos revisada | Completo |
| Reconstrucción de visibilidad documentada | Completo |
| Funciones actuales revisadas | Completo |
| Revisión preliminar de RLS y seguridad | Completo |
| Auditoría individual de permisos y funciones | Pendiente |
| Auditoría económica integral | Pendiente |
| Pruebas integrales de funcionamiento | Pendiente |
| Revisión final de documentación y README | Pendiente |
| Fusión con `main` | No realizada |

## 11. Estado de la rama

Última verificación:

- Repositorio: `Femistri/night-xity`
- Rama: `reconciliar-migraciones-supabase-2026-12`
- Commits adelante de `main`: **17**
- Commits detrás de `main`: **0**
- Último commit verificado: `e89f79a6be77974570dc22abde6a55ae192cc8a3`

La rama contiene cambios que todavía no se han integrado a `main`.

No fusionar hasta completar las verificaciones pendientes.

## 12. Pendientes adicionales

### 12.1. Catálogo de inventario

**Estado: conciliación cerrada el 9 de diciembre de 2026.**

La revisión del catálogo JSON y de `public.catalogo_productos` quedó concluida:

- El archivo JSON contiene 175 registros.
- Se identificaron 17 filas vacías, excluidas del universo de comparación.
- Supabase contiene 158 registros activos.
- Se compararon 151 registros dentro del alcance acordado, sin diferencias pendientes que requieran cambios en Supabase.
- Los casos expresamente excluidos por el usuario permanecen fuera de esta conciliación y no deben reabrirse.

La revisión se realizó contra el catálogo maestro. No se modificaron datos de Supabase ni archivos de catálogo en GitHub.

Se conserva la semántica de existencias:

- `NULL` o `JSON null`: suministro ilimitado.
- Valor entero, incluido `0`: existencia finita.

No debe interpretarse el valor cero como suministro ilimitado.

### 12.2. Integridad de los sistemas económicos

Se debe comprobar de manera integral:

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

Es indispensable conservar la separación entre los ciclos de vivienda de 42 días y los ciclos de obligaciones y eventos de 21 días.

### 12.3. Seguridad

La revisión debe profundizar en:

- Políticas RLS por tabla.
- Permisos de lectura y escritura.
- Funciones `SECURITY DEFINER`.
- Validación de identidad y roles.
- Autorizaciones del DM.
- Escrituras directas mediante la clave publicable.
- Protección de datos privados de personajes.

## Conclusión general de la reconciliación

La reconciliación de Night Xity ha avanzado de una recuperación documental inicial a una comparación técnica del historial de migraciones y del estado actual de Supabase.

Se verificaron 27 versiones registradas en Supabase y 32 archivos SQL en GitHub. La comparación permitió identificar 24 coincidencias exactas, tres diferencias limitadas a comentarios o espacios en blanco, dos diferencias de prefijos de versión y cinco archivos sin correspondencia directa en el historial consultado.

También se revisó el estado actual de las funciones relacionadas con administración de personajes, vivienda, pagos, obligaciones, mora y eventos. Se documentaron las diferencias entre la funcionalidad existente y la evidencia histórica disponible.

La revisión preliminar de seguridad confirmó que las 16 tablas públicas base examinadas tienen RLS habilitado, pero también identificó advertencias que requieren una auditoría individual de permisos y funciones.

**El estado actual es de reconciliación documental y comparación técnica avanzada, con auditorías de seguridad, economía y funcionamiento integral todavía pendientes.**

La siguiente fase debe concentrarse en verificar las autorizaciones y dependencias de las funciones y probar los flujos económicos de extremo a extremo. La conciliación del catálogo de inventario está cerrada y no forma parte de los pendientes.flujos económicos de extremo a extremo.

Hasta completar estas verificaciones, no se deberán ejecutar nuevamente las migraciones recuperadas ni fusionar la rama de reconciliación con `main`.

El objetivo final es contar con un repositorio que represente de manera confiable el estado de producción y permita continuar desarrollando Night Xity sin perder funcionalidades, datos ni integridad económica.
