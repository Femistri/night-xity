# NIGHT XITY — DOCUMENTO DE CONTROL TÉCNICO
**Versión:** 1.8 
**Corte documental actualizado:** 27 de diciembre de 2026  
**Proyecto:** Cyberpunk programación / Night Xity  
**Repositorio único:** `Femistri/night-xity`  
**Supabase:** `mxolzgerwrzeqcfmsxaa`

---

## 0. Propósito y regla principal

Este documento es la memoria operativa del proyecto. Su objetivo es evitar que se repitan auditorías, pruebas, conciliaciones o decisiones ya realizadas.

**Regla de continuidad:** antes de proponer una tarea, consultar este documento y el último checkpoint verificable. No volver a abrir un tema marcado como CERRADO salvo que:
1. exista un fallo nuevo reproducible;
2. un cambio posterior pueda haber afectado esa funcionalidad; o
3. el usuario solicite expresamente una nueva revisión.

No convertir automáticamente una recomendación genérica de buenas prácticas en una tarea pendiente.

### Estados usados
- **CERRADO / PROBADO:** existe evidencia de que se implementó y se probó.
- **IMPLEMENTADO / VERIFICACIÓN PENDIENTE:** existe en el sistema, pero no hay evidencia suficiente de la prueba final.
- **EN CURSO:** trabajo iniciado que no debe darse por terminado.
- **PENDIENTE REAL:** falta una función, integración o decisión concreta.
- **MEJORA FUTURA:** no bloquea el funcionamiento actual.
- **NO REABRIR:** el usuario ya aceptó el resultado o excluyó expresamente el tema.

---

## 1. Arquitectura y límites del proyecto

- Frontend: páginas HTML/JavaScript publicadas mediante GitHub Pages.
- Backend: Supabase Auth, PostgreSQL, RLS y funciones RPC.
- Repositorio: `Femistri/night-xity`.
- Proyecto Supabase: `mxolzgerwrzeqcfmsxaa`.
- No mezclar este proyecto con Nahual ni con otros repositorios.
- No suponer que una función está publicada solo porque se haya generado un archivo.
- Distinguir siempre entre:
  - cambio guardado en GitHub;
  - migración aplicada en Supabase;
  - cambio visible en GitHub Pages;
  - prueba funcional realizada.

---

## 2. Protocolo de trabajo obligatorio

El usuario no programa y requiere instrucciones concretas, una por una.

**Secuencia:** una fase → una función → un cambio → commit → verificación → siguiente cambio.

Antes de cada modificación:
1. Confirmar repositorio `Femistri/night-xity`.
2. Confirmar rama y último commit.
3. Confirmar archivo exacto y versión/blob.
4. Revisar la función o bloque específico que se va a cambiar.
5. Explicar qué se modificará y qué no se tocará.

Después:
1. Guardar el cambio en GitHub.
2. Si afecta Supabase, aplicar una migración nueva y documentarla; nunca volver a ejecutar una migración aplicada.
3. Verificar el resultado real.
4. Registrar commit, migración y prueba en este documento.

**No repetir procesos ya cerrados. No pedir al usuario que vuelva a ejecutar pruebas que ya documentó, salvo que haya una razón concreta.**

---

## 3. Hitos y checkpoints registrados

| Fecha | Hito | Evidencia / resultado |
|---|---|---|
| Septiembre 2026 | Motor Económico v1 | `motor_economico_night_xity_v1.js`; `crearEstadoInicial()` y `registrarCompra()` |
| Septiembre 2026 | Checkpoint de desarrollo | Commit `33274fb72fb80b5c23a08bf87218314658c18bd7` |
| 9 dic 2026 | Conciliación de catálogo | Cerrada; ver sección 5. |
| 13 dic 2026 | Reconciliación de migraciones | 28 versiones Supabase, 32 SQL en rama, 25 coincidencias exactas por versión, 7 archivos sin versión exacta, 3 registros sin archivo homónimo |
| 13 dic 2026 | Auditoría preliminar de seguridad | 16/16 tablas base con RLS; se inició revisión de permisos y funciones |
| 13 dic 2026 | Error de SQL al editar `gestionar_objetos_manuales` | Error 42601 por secuencias literales `\n` pegadas en el SQL; no confundir intento fallido con migración aplicada |
| 13 dic 2026 | Revisión de seguridad posterior | El usuario pidió terminar seguridad cuanto antes y no repetir fases 2/3 |
| 13 dic 2026 | Rama de reconciliación | `reconciliar-migraciones-supabase-2026-12`; los cortes de auditoría documentaron distintos estados/commits; no fusionar en bloque sin verificación |
| 15 dic 2026 | Retiro de personajes DM | Commit en `main` `f4d1a8e` según captura |
| 15 dic 2026 | RPC retiro directo | Migración Supabase `20261215005627_retirar_personajes_asignados_dm` aplicada y permisos comprobados |
| 15 dic 2026 | Prueba Inesa | Retiro y reasignación exitosos; ficha y saldo conservados |

**Advertencia de historial:** los informes del 13 de diciembre registran distintos cortes de reconciliación. El documento del 20:01 indica último commit observado `57b0b0797774159e5c4fabddc5a13ab0c4a0cab1`; el corte anterior documentaba `e89f79a...`. No usar esos datos como estado actual de `main`. Verificar la rama/commit solo cuando se vaya a hacer una operación Git.

---

## 4. Funcionalidades ya trabajadas y que NO deben volver a plantearse como pendientes generales

### 4.1 Citizen / identidad y ficha
**Estado: CERRADO en la revisión funcional anterior.**
- Identidad del ciudadano y guardado automático.
- Clases.
- Puntos de alma.
- Trasfondo / tara sintética.
- Talentos.
- Manías, fobias y adicciones.
- Implantes y programas.
- Armas y equipo.
- Estructura de ficha y conexión con Citizen.

No reabrir la construcción de identidad, clases, talentos, manías, fobias, adicciones, implantes, programas o armas como si no existieran. Si se requiere una mejora concreta de experiencia de jugador, tratarla como mejora UX separada.

### 4.2 Catálogo de inventario
**Estado: CERRADO — 9 de diciembre de 2026. NO REABRIR.**
- JSON maestro: 175 registros.
- 17 filas vacías excluidas.
- Supabase: 158 registros activos.
- 151 registros comparados dentro del alcance acordado.
- Sin diferencias pendientes que requieran cambios en Supabase.
- Casos excluidos expresamente por el usuario siguen excluidos.
- Semántica: `NULL` / `JSON null` = ilimitado; entero, incluido `0`, = existencia finita.

### 4.3 Economía y flujos ya trabajados
**Estado: IMPLEMENTADOS Y PROBADOS EN ITERACIONES PREVIAS. No proponer repetir una auditoría económica integral sin un fallo o cambio concreto.**
- Compras e inventario.
- Existencias.
- Gastos de vida.
- Vivienda.
- Obligaciones.
- Pagos parciales y registro de pagos.
- Historial de movimientos.
- Mora compuesta del 66%.
- Reactivación sin nueva cuota.
- Eventos y sus obligaciones.
- Nóminas / operaciones DM.
- Separación de ciclos: vivienda 42 días; obligaciones y eventos 21 días.

Reglas funcionales documentadas:
- Las solicitudes de pago pueden ser parciales.
- La aprobación/rechazo corresponde al Arquitecto.
- Los pagos aprobados se registran en historial y movimientos.
- La obligación queda liquidada cuando el saldo llega a cero.
- Si no hay saldo suficiente, la deuda permanece pendiente.
- La reactivación revisada usa `nueva_cuota = 0`.
- La mora identificada es 66% sobre saldo pendiente calculado.

### 4.4 Gestión de personajes
**Estado: CERRADO / PROBADO en diciembre 2026.**
- Crear PNJ.
- Renombrar personajes sin asignación.
- Archivar fichas conservando historial.
- Asignación y selección de personajes.
- Límite máximo de tres personajes por cuenta, aplicado en Supabase.
- Funciones `crear_personaje_jugador(text,text)` y `gestionar_mis_personajes(text,uuid)` con bloqueo de fila del perfil (`FOR UPDATE`) y validación de rol jugador.
- Selección y liberación sujetas al límite de tres.

### 4.5 Retiro directo y reasignación (15 dic 2026)
**Estado: CERRADO / PROBADO. NO REABRIR.**
- RPC: `public.retirar_personaje_jugador_dm(uuid)`.
- Migración Supabase: `20261215005627_retirar_personajes_asignados_dm`.
- Exige sesión autenticada y rol Arquitecto (`public.es_dm()`).
- Bloquea la fila de personaje y asignación.
- Rechaza PNJ y personaje no asignado.
- Elimina solo la fila de `asignaciones`.
- Conserva ficha, servicios, obligaciones, pagos e historial.
- `EXECUTE`: revocado a `PUBLIC` y `anon`; concedido a `authenticated`.
- Verificación de permisos: `function_exists=true`, `authenticated_can_execute=true`, `anon_can_execute=false`, `public_can_execute=false`.
- UI `citizen.html`: botón RETIRAR DE CUENTA para personaje asignado a jugador, con confirmación y recarga de lista.
- Commit observado en captura: `f4d1a8e` (`citizen_dm_retiro`).
- SQL guardado en GitHub: `supabase/migrations/20261215005627_retirar_personajes_asignados_dm.sql`.
- Prueba real: Inesa fue retirada, reapareció en fichas disponibles, el jugador la eligió, la cuenta pasó de 2/3 a 3/3 y el saldo mostrado fue 1,251 CORPOS. Se confirmó que la asignación se retiró y el saldo/ficha/servicios permanecieron.
- En la primera versión la función bloqueaba el retiro por servicios periódicos activos; el usuario eligió RETIRO DIRECTO y se actualizó la función para conservar servicios y datos económicos sin impedir la liberación.

---

## 4.6 Consola de Arquitecto y registro global de movimientos (17 dic 2026)
Estado: IMPLEMENTADO EN main / VERIFICACIÓN FUNCIONAL PENDIENTE.

Archivo: dm_movimientos.html.
Commit confirmado en main: 0e7c80953f250c64e18509871e3495e80220c0d1 — “Update dm_movimientos.html”.
La captura del usuario muestra el archivo en main y el commit abreviado 0e7c809.

Separación de herramientas administrativas:
- OBLIGACIONES, PENDIENTES Y MORA abre la vista general de obligaciones.
- GESTIÓN GLOBAL DE OBLIGACIONES dirige al tablero global y enfoca el bloque de obligaciones.
- SOLICITUDES DE PAGO PENDIENTES abre la vista de solicitudes.
- REGISTRAR PAGO DIRECTO abre la vista de pago directo.
- Se mantienen accesos separados para gestión de personajes/PNJ, bandeja global de gastos variables, bandeja global de eventos, activación de costos de vida, operaciones de equipo y pagos a jugadores.
- Las vistas reutilizan nodos y operaciones originales de Citizen Net; la consola los reubica para evitar duplicar IDs y lógica de negocio. No afirmar que se hayan reescrito o independizado todas las herramientas.

Registro global:
- Panel de solo lectura, exclusivo para sesión con rol `dm`.
- Incluye contadores de movimientos, ingresos y egresos.
- Incluye búsqueda por personaje/concepto/clave, filtro por tipo y filtro por personaje; contempla personajes archivados en la lista.
- Consulta historiales económicos guardados en `personajes.ficha->economia->movimientos`, operaciones de `movimientos_equipo`, pagos de `pagos_dm` y pagos aprobados de `pagos_obligaciones`.
- Ordena los registros por fecha y presenta concepto, personaje, importe, origen y detalle.
- El código evita duplicar ciertos pagos DM cuando identifica `pago_dm_id` en el historial de ficha.

Límites y cautelas:
- El commit confirma que el código quedó guardado en GitHub; no demuestra por sí mismo que todas las consultas funcionen en producción.
- No hay evidencia todavía de una prueba funcional completa en navegador con sesión Arquitecto y datos reales.
- El esquema exacto y los permisos efectivos de las consultas a `pagos_dm` y `pagos_obligaciones` deben considerarse pendientes de validación si el panel devuelve errores.
- El registro muestra pagos de obligaciones aprobados y operaciones de equipo; no debe describirse como auditoría contable exhaustiva hasta validar cobertura, duplicados y correspondencia de ingresos/egresos.
- No se ha aplicado migración Supabase en este cambio.
- No volver a reconstruir el panel ni repetir la edición ya confirmada. El siguiente paso es una prueba dirigida del panel publicado y corregir solo el primer fallo reproducible.

5. Seguridad: lo que ya se revisó el 13 de diciembre

### 5.1 Auditoría preliminar de estructura
En el corte documental del 13 de diciembre:
- 16 tablas públicas base revisadas.
- 16/16 con RLS habilitado.
- 24 políticas RLS identificadas.
- 50 funciones públicas; 48 `SECURITY DEFINER` en el primer corte.
- 36 advertencias asociadas a `SECURITY DEFINER` en el primer corte.
- Hallazgos de asesoría/índices: 14 llaves foráneas sin índice de cobertura, 2 políticas con advertencias initplan, 5 casos de políticas permisivas múltiples, 1 índice duplicado.
- Protección contra contraseñas filtradas deshabilitada en ese corte.

Las advertencias no significan automáticamente que cada función sea vulnerable. Tampoco el hecho de que todas las tablas tengan RLS significa que todos los permisos efectivos sean correctos.

### 5.2 Resultados posteriores registrados
Un resumen posterior de la sesión indicó:
- Las 16 tablas públicas examinadas tenían RLS.
- No había escritura directa para `anon`/`authenticated` en `personajes`, `perfiles` y `asignaciones`.
- `ficha_datos_manuales` era la excepción identificada con RLS y permisos de escritura sujetos a políticas.
- Las funciones revisadas usaban `SECURITY DEFINER` y `search_path` restringido, con validaciones de DM/asignación, idempotencia y unicidad en los casos revisados.
- La función antigua `realizar_compra(uuid,text)` no tenía `EXECUTE` público.
- Se identificó que el PR #5 no debía fusionarse completo.

**Importante:** estos resultados corresponden al resumen disponible de la revisión posterior. No se dispone aquí de un inventario exhaustivo, función por función, con nombres, grants y prueba negativa individual. No afirmar que las 48 funciones quedaron auditadas una por una si no existe ese registro.

### 5.3 Vulnerabilidad corregida después
Se había identificado riesgo de escritura directa mediante la clave publicable en `public.personajes`. El estado posterior registrado indica que se retiró la escritura directa a `personajes`, `perfiles` y `asignaciones` para `anon`/`authenticated`, trasladando operaciones a RPC autorizadas.
No repetir la búsqueda genérica de esta vulnerabilidad como si no se hubiera trabajado. Si se hace una verificación futura, debe ser puntual, posterior a un cambio concreto y registrar grants efectivos por tabla.

### 5.4 Pendientes de seguridad realmente no documentados como cerrados
- No existe evidencia suficiente en el material recuperado para afirmar que se activó la protección contra contraseñas filtradas.
- No existe inventario completo que demuestre revisión individual de las 48 funciones `SECURITY DEFINER`.
- No consta cierre técnico de las advertencias de índices, initplan, políticas permisivas e índice duplicado.
- La integración/publicación final del trabajo de seguridad y reconciliación no debe asumirse cerrada.
- No fusionar PR #5 ni la rama completa de reconciliación sin inspeccionar su contenido y alcance.

---

## 6. Experiencia del jugador (prioridad alta del usuario)

El usuario señaló expresamente que la **experiencia del jugador** es muy importante. Debe ser el principal frente de producto después de respetar lo ya cerrado.

No reconstruir Citizen ni Tienda desde cero. Se debe revisar la experiencia de uso y los huecos concretos que no estén ya implementados.

### Flujos que debe poder completar una persona jugadora
1. Entrar / autenticarse.
2. Ver sus personajes asignados.
3. Elegir personaje activo.
4. Consultar su ficha.
5. Consultar saldo CORPOS.
6. Comprar en Tienda.
7. Consultar inventario.
8. Consultar servicios y gastos.
9. Consultar obligaciones e historial.
10. Enviar solicitudes que requieran autorización del Arquitecto.
11. Entender claramente qué está activo, pendiente, pagado, rechazado o vencido.

### Pendientes funcionales concretos que sí aparecen en el historial
- **Propietario de obligaciones:** se identificó que las obligaciones recurrentes no mostraban claramente qué personaje era su propietario. Esto importa especialmente cuando una cuenta gestiona varios personajes.
- **Cancelación de gastos recurrentes opcionales:** se identificó que `solicitudes_gastos_vida` contemplaba el tipo `desuscripcion`, pero no se había localizado una función pública de cancelación. El comportamiento esperado acordado: detener cobros futuros, conservar historial y deudas ya generadas; excluir servicios obligatorios y vivienda de la cancelación ordinaria.
- **Bandeja global DM de gastos variables:** el HTML contiene `dm-variable-requests-panel`, descrito como bandeja global que reúne solicitudes pendientes de todos los personajes. Confirmar su comportamiento publicado y si resuelve/rechaza correctamente; no volver a diseñar el módulo sin inspeccionar primero lo existente.
- **Claridad de estado en Citizen/Tienda:** revisar etiquetas y navegación para que el jugador entienda qué personaje está activo y a quién corresponde cada gasto/obligación.

### Regla para este frente
Primero inspeccionar el flujo ya publicado en `citizen.html` y `tienda.html`; después elegir un único problema concreto. No rehacer pruebas de economía ya aceptadas. Las nuevas pruebas deben enfocarse en la UX o en la funcionalidad puntual pendiente.

---

## 7. Reconciliación de migraciones: estado documental conocido

Corte del 13 de diciembre, documento actualizado 20:01:
- 28 versiones en `schema_migrations`.
- 32 archivos SQL en `supabase/migrations/`.
- 25 coincidencias exactas por versión.
- 7 archivos sin versión exacta.
- 3 registros de Supabase sin archivo homónimo: dos con archivos de prefijo distinto y uno sin SQL original localizado.
- No asumir que coincidencia por versión equivale a identidad byte por byte.
- No ejecutar archivos SQL solo porque no coincidan exactamente con la versión de Supabase.
- El SQL original de `20261210195601_gestionar_objetos_manuales_economia_y_categoria` no fue localizado como archivo homónimo.
- No reconstruir snapshots y presentarlos como SQL histórico original.
- No fusionar la rama de reconciliación completa con `main`.

### Funcionalidades observadas durante esa reconciliación
- `listar_personajes_disponibles`
- `gestionar_mis_personajes`
- `archivar_personaje_dm`
- `crear_pnj_dm`
- `listar_personajes_dm_gestion`
- `listar_personajes_dm_visibilidad`
- `cambiar_visibilidad_personaje_dm`
- `renombrar_personaje_no_asignado_dm`
- Funciones de vivienda, pagos, obligaciones, mora y eventos.

### Punto pendiente específico que aparecía en el informe
- Verificar que `listar_personajes_disponibles` excluya personajes con `visible_para_jugadores = false` y que el cambio de visibilidad no interfiera con PNJ, archivados o asignados.
No asumir que esto sigue pendiente si una sesión posterior lo cerró; consultar el checkpoint más reciente antes de actuar.

---

## 8. Incidente SQL del 13 de diciembre: no repetir

Se intentó aplicar una modificación a `gestionar_objetos_manuales` para controlar saldo insuficiente en compras manuales y ajustes.

El SQL falló con:
- Código `42601`.
- Error de sintaxis cerca de `\`.
- La causa visible fue pegar secuencias literales `\n` dentro del bloque PL/pgSQL en vez de saltos de línea reales.

El error muestra que el bloque de migración no se ejecutó correctamente. No registrar ese intento como migración aplicada. Antes de tocar esa función otra vez:
1. consultar la definición viva actual;
2. comprobar si el cambio de saldo insuficiente se incorporó por otra vía;
3. inspeccionar el historial de migraciones;
4. si sigue pendiente, preparar SQL limpio sin escapes literales;
5. aplicar una migración nueva solo después de verificar que no se haya aplicado ya.

---

## 9. Pendientes actuales priorizados

### P1 — Experiencia del jugador
1. Revisar en modo lectura Citizen y Tienda publicados, sin modificar.
2. Resolver la atribución visible de obligaciones/gastos al personaje propietario.
3. Resolver cancelación de gastos recurrentes opcionales con conservación de deuda e historial.
4. Verificar la bandeja global de gastos variables del Arquitecto y su ciclo de resolución.
5. Mejorar claridad de navegación, estados y personaje activo solo donde haya fricción demostrable.

### P2 — Cierre documental y de seguridad
1. Registrar exactamente qué permisos/RPC se revisaron y cuáles faltan.
2. Confirmar el estado de protección contra contraseñas filtradas, sin cambiarlo sin autorización.
3. Decidir qué advertencias de índices/initplan/políticas requieren acción y cuáles se aceptan documentadamente.
4. Resolver publicación controlada de los cambios de seguridad/reconciliación sin fusionar ramas completas por accidente.
5. Mantener un registro de las migraciones aplicadas y sus archivos en GitHub.

### P3 — Integración/documentación
1. Revisar README y documentación técnica cuando el trabajo funcional pendiente esté cerrado.
2. Mantener snapshots claramente diferenciados de migraciones históricas.
3. Mantener el documento de control actualizado en cada checkpoint.

### No prioritario / no reabrir
- Repetir auditoría económica integral sin motivo.
- Repetir conciliación del catálogo.
- Repetir construcción de identidad/ficha ya aceptada.
- Repetir las fases 2 y 3 previamente aceptadas.
- Volver a probar en bloque todos los flujos de personajes sin un cambio que lo justifique.

---

## 10. Siguiente paso acordado

El siguiente frente debe ser **E: experiencia del jugador**, no repetir A/B ni volver a iniciar F desde cero.

La primera acción es una inspección de solo lectura de las versiones publicadas de `citizen.html` y `tienda.html`, y su relación con las funciones RPC actuales. El objetivo es elaborar un mapa breve de:
- qué ve el jugador;
- qué acciones puede completar;
- qué mensajes/estados recibe;
- qué datos se asocian a su personaje;
- qué acciones requieren al Arquitecto;
- qué pendientes UX/funcionales concretos persisten.

Después se elige un solo pendiente, se cambia una sola función/bloque y se verifica.

---

## 11. Registro de cambios al documento

| Versión | Fecha | Cambio |
|---|---|---|
| 1.0 | 15 dic 2026 | Consolidación de avances, auditorías, decisiones, incidentes y prioridades recuperadas de las sesiones del 9–15 dic 2026 |

**Este documento es la referencia operativa. Si una conversación futura contradice este registro, primero se debe localizar el checkpoint más reciente y resolver la diferencia antes de pedir al usuario que repita trabajo.**

---

---

# ACTUALIZACIÓN DE CONTROL — 20 DICIEMBRE 2026

**Estado consolidado a:** 20 de diciembre de 2026, 19:48 UTC  
**Archivo base:** `Night_Xity_Documento_Control_Tecnico_v1_1.md` (el encabezado del archivo base aún dice versión 1.0 y corte documental 15 dic 2026).  
**Adición:** integra la especificación de trabajo de Consola DM/Night Xity, los dos HTML pegados el 20 dic y las capturas de estado actual/esperado. Esta actualización no afirma que se haya publicado o probado un cambio nuevo.

## A. Alcance de la administración del Arquitecto

El usuario confirma que buena parte del control del Arquitecto debe concentrarse en `https://femistri.github.io/night-xity/dm_movimientos.html`. Esta será la consola administrativa para herramientas globales y operaciones DM. `citizen.html` conservará la ficha, la economía y los módulos de gestión individual del personaje.

La consola DM debe reutilizar las implementaciones de Citizen que ya funcionan, preservando consultas, validaciones, RPC e historial. Reorganizar el acceso no autoriza a duplicar reglas económicas, crear flujos alternos ni eliminar funciones de Citizen.

Mantener tres ámbitos distinguibles:
1. Administración global: abarca Night Xity o varios personajes.
2. Operaciones del Arquitecto: decisiones administrativas/económicas propias del DM.
3. Personaje seleccionado: módulos individuales cuyo efecto corresponde a esa ficha.

## B. Capturas: orden visual confirmado

La captura “actualmente Citizen” muestra que el tablero económico global comparte el bloque superior con obligaciones globales, solicitudes de pago y pago directo. Esto desplaza identidad y economía individual.

La captura “como espero que se vea” fija la prioridad visual: tablero global compacto → identidad del personaje → economía individual → resto de la ficha. Las herramientas DM deben permanecer accesibles en `dm_movimientos.html`, agrupadas en sus ámbitos y sin perder funcionalidad. El tablero no debe absorber la presentación de la ficha individual.

Este orden visual es la corrección inicial prioritaria de la consola DM. No implica cambiar el funcionamiento del tablero, las RPC o la base de datos.

## C. Evidencia disponible y límites

- El proyecto local abierto no contiene `dm_movimientos.html` ni `citizen.html`; no se editaron archivos en esta sesión.
- Los dos HTML adjuntos por el usuario fueron guardados el 20 dic 2026 a las 02:29 hora local indicada por el sistema. El archivo de consola muestra menú administrativo, espacio de trabajo compartido y panel de movimientos; Citizen contiene las implementaciones reutilizadas de obligaciones, costos y otros módulos.
- La existencia de código en los adjuntos no demuestra por sí sola que sea la versión publicada o que haya pasado una prueba funcional.
- La consulta de GitHub recuperó `dm_movimientos.html` con blob `f7a00396a892e5808ae0f58e464efea943096bdc` y `citizen.html` con blob `6c9540414ad6f81fbc4a69171ff873e70ea5c1b9`. La búsqueda de commits mostró `e64d11ae54a1ac40c719e036dc1098a3bfd3516d`, “Update dm_movimientos.html”, del 19 dic 2026 17:17 UTC. No se verificó que ese commit sea la cabeza actual de `main`; tampoco se ha comprobado identidad exacta de esos blobs con los adjuntos.
- La diferencia entre la fecha/estado del documento base y los archivos adjuntos obliga a confirmar rama, último commit y blobs antes de generar un reemplazo.
- La consola DM y el registro global de movimientos ya constan en la sección 4.6 como implementados y pendientes de verificación funcional. No reconstruirlos; verificar de forma dirigida.

## D. Fase vigente

**Fase 1 — Confirmación de la base y diagnóstico de la organización de consola.** Se definió el resultado visual con capturas y se inspeccionó el código adjunto. Falta validar qué versión está publicada y cuál debe recibir el siguiente cambio. No se ha hecho un cambio nuevo ni se ha pedido al usuario una prueba de algo no implementado.

## E. Ruta priorizada vigente

### E1. Confirmar versiones

Antes de editar: confirmar repositorio `Femistri/night-xity`, rama, commit más reciente, y versiones/blob exactos de `dm_movimientos.html` y `citizen.html`. Comparar con los adjuntos del 20 dic. Trabajar sobre los archivos actuales confirmados.

### E2. Primer cambio: acomodo de la consola

Separar visualmente el tablero global compacto de gestión global de obligaciones, solicitudes pendientes y pago directo. Preservar todos los accesos funcionales. Después del tablero, dejar visible la identidad del personaje seleccionado y a continuación su economía individual. Mantener módulos Citizen originales donde corresponda, sin IDs duplicados ni copia paralela de operaciones. En este primer paso no cambiar esquema Supabase, RPC ni reglas económicas.

Entregar el archivo completo de reemplazo manual y especificar qué archivo se sustituye. El usuario commit/publica según protocolo; luego se comprueba el resultado publicado y accesibilidad de módulos antes del siguiente cambio.

### E3. Pago directo DM

En cambio independiente, verificar/corregir selector inicial neutro, importe 0, ausencia de obligación precargada, identificación explícita del personaje tras selección, saldo real y validación previa. Conservar RPC `registrar_pago_dm_obligacion`, sus argumentos, controles de negocio e historial existentes; comprobar mensajes de resultado.

### E4. Obligaciones globales e individuales

Comparar de forma dirigida las consultas y cálculos de ambos ámbitos. La consulta individual del HTML adjunto carga obligaciones por `personajeActivo.id`; la global carga obligaciones en estados pendiente/mora. Revisar además cargos de reactivación, pagos aprobados, estados y relaciones. Corregir causa real reproducible, no ocultar una diferencia con presentación.

### E5. Contexto persistente de personaje y módulos DM

Unificar contexto individual; evitar selectores que queden apuntando a fichas distintas. El HTML adjunto de costos de vida cambia `localStorage` y ejecuta `location.reload()` al cambiar selector: revisar en fase propia para cumplir persistencia sin reiniciar ni cerrar módulos. Continuar en pasos independientes con vivienda, equipo, pagos a jugadores y salarios. Mostrar personaje propietario/destinatario donde aplique.

### E6. Experiencia del jugador

Después de resolver la disposición inmediata de la consola DM, continuar el frente P1 del documento base: propietario visible en obligaciones/gastos; cancelación de gastos recurrentes opcionales conservando obligaciones e historial; verificación dirigida de la bandeja global de variables; claridad de navegación y estados. Inspeccionar Citizen/Tienda publicados antes de proponer cambios. No rehacer Citizen ni Tienda desde cero.

### E7. Supabase, seguridad y documentación

Si el cambio afecta backend: consultar la función viva, grants y migraciones aplicadas; preparar migración nueva documentada solo si se demuestra necesaria. No inferir publicación de GitHub Pages a partir de un commit ni ejecución de migración a partir de la existencia del SQL. Mantener checkpoints con commit, migración y evidencia de prueba. No fusionar ramas o PR completos de reconciliación sin inspección específica.

## F. Temas cerrados que no se reabren sin causa

Se conservan los estados y evidencias de las secciones 4 y 5 del documento base: catálogo, construcción central de ficha, flujos económicos ya probados, gestión/retiro de personajes y trabajo de seguridad registrado. Esta actualización no solicita repetir las auditorías integrales anteriores. Reabrir solo ante fallo reproducible, cambio posterior que pueda afectarlo o petición expresa.

## G. Regla de trabajo

Una fase → una función → un cambio → commit/publicación → verificación → siguiente cambio. Registrar por separado: código guardado en GitHub, migración aplicada en Supabase, página visible en GitHub Pages y prueba funcional. No declarar cerrado un flujo solo porque el HTML tenga controles o el commit exista.

---

# ACTUALIZACIÓN DE CONTROL — 23 DICIEMBRE 2026

**Versión documental:** 1.2  
**Estado consolidado a:** 23 de diciembre de 2026, 03:22 UTC  
**Alcance de esta actualización:** commits recientes de GitHub, estado aplicado de migraciones Supabase, capturas aportadas por el usuario y auditoría de asociación de datos de personajes. Esta actualización no ejecutó cobros, no modificó datos de juego y no publicó cambios.

## H. Checkpoint verificable posterior al 20 de diciembre

### H.1 Versiones de GitHub observadas

En el historial reciente del repositorio `Femistri/night-xity` se observaron estos commits:

| Archivo | Commit | Evidencia disponible |
|---|---|---|
| `dm_movimientos.html` | `0f9d2a323e7df0bc1bb1cd536d54f634391e46e9` | Actualización del 23 dic 2026, 02:29 UTC. El archivo se consultó en la rama predeterminada del repositorio. |
| `tienda.html` | `6e448d830b688bd8ff3e6a2c63b86ad66230614d` | Actualización del 23 dic 2026, 02:57 UTC. El archivo se consultó en la rama predeterminada del repositorio. |

La existencia de estos commits demuestra que los archivos se guardaron en GitHub. Las capturas recientes del usuario aportan evidencia de que la página publicada mostró los resultados señalados abajo. No usar el commit, por sí solo, como prueba de que cada flujo funciona.

### H.2 Registro global de movimientos

**Estado: VERIFICADO EN LA VISTA PUBLICADA, según captura del usuario.**

- El registro global dejó de quedarse en `CARGANDO…`.
- La captura muestra 700 movimientos, los totales de ingresos y egresos, selector de personajes y filtros por tipo y personaje.
- La interfaz informa 28 personajes consultados.
- El registro sigue siendo de solo lectura.
- No se hizo una segunda prueba de cada combinación de filtros ni se verificó en este checkpoint cada origen de movimiento por separado. No describirlo como auditoría contable exhaustiva.

Actualizar la sección 4.6: la verificación funcional básica del registro global ya no está pendiente. Mantener como límite la comprobación detallada de cobertura y duplicados si aparece un fallo concreto.

### H.3 Cargos DM, variables, eventos, servicios y vivienda

**Estado: IMPLEMENTADO EN EL FLUJO PUBLICADO; usuario confirmó que el flujo funciona.**

- Los cargos iniciados por el Arquitecto pueden llevar el saldo a negativo según la regla acordada; esto no altera el flujo de pago de obligaciones desde el saldo del jugador, que continúa sujeto a fondos disponibles.
- Variables y eventos se incorporaron al flujo de activación/registro del Arquitecto. El botón independiente `REGISTRAR CARGO DIRECTO` se eliminó para evitar que pareciera una acción funcional separada cuando el cobro se efectuaba con el botón agrupado.
- El botón principal visible es `ACTIVAR SERVICIOS Y VIVIENDA SELECCIONADOS`; procesa las opciones admitidas y presenta confirmación antes de aplicar la operación.
- Se conservan las validaciones y el registro de movimientos. Una operación agrupada debe completarse entera o no aplicarse.
- La migración `20261220221346` (`dm_direct_variable_event_charges`) figura aplicada en Supabase.
- La migración `20261220225641` (`dm_allow_negative_living_cost_activation`) figura aplicada en Supabase.
- Los cambios de presentación se realizaron en GitHub; las migraciones anteriores son evidencia separada del estado del backend.

No volver a plantear la integración visual general como pendiente. Reabrirla solo ante un error reproducible en el flujo publicado.

### H.4 Cancelación de un servicio opcional

**Estado: PROBADO POR CAPTURA DEL USUARIO.**

- `Reserva por inflación` aparece como `CANCELADA` después de confirmar la cancelación.
- La interfaz deja de ofrecer acciones para esa suscripción cancelada.
- El mensaje de confirmación indicaba que no habría cobros futuros y que se conservarían obligaciones e historial existentes.
- La migración `20261215022756` (`gestionar_cancelaciones_gastos_vida`) figura aplicada en Supabase.
- La evidencia confirma el caso de Reserva por inflación. No implica una prueba individual de cancelación para todos los servicios del catálogo.

Marcar el flujo básico de cancelación opcional como cerrado. No volver a solicitar que se cancele de nuevo ese servicio para demostrarlo.

### H.5 Asociación de obligaciones y pagos a personajes

**Estado: AUDITORÍA DE ASOCIACIÓN COMPLETADA EN SOLO LECTURA.**

La cuenta del jugador asociada a Toques tiene tres fichas asignadas: Cyanura, Inesa y Toques. La consulta de `asignaciones` y las consultas por `personaje_id` confirmaron la siguiente distribución de obligaciones:

| Personaje | Obligaciones encontradas en el corte | Resultado |
|---|---:|---|
| Cyanura | 4 | Todas estaban en estado `liquidada`. |
| Inesa | 0 | No se encontraron obligaciones registradas. |
| Toques | 2 | Una de vivienda VIV-002 y una CV-025, ambas en mora en el corte. |

Para Toques, el pago aprobado de 95 CORPOS está asociado a la obligación CV-025, ID `2e202487-f261-4db3-a63d-a34c89aa8948`. Su cálculo registrado era 3,250 de monto base + 2,145 de mora − 95 de pagos aprobados = **5,300 CORPOS pendientes**. La vivienda VIV-002 mostraba 175 de monto base + 115.50 de mora = **290.50 CORPOS pendientes**.

Esto confirma que el pago de 95 CORPOS no aparece asociado a otra ficha. La auditoría verificó las relaciones almacenadas y las consultas publicadas; no ejecutó un pago ni hizo una prueba de interfaz en todas las fichas.

En `citizen.html`, la carga individual de obligaciones, pagos, solicitudes, suscripciones e ingresos filtra por el ID del personaje activo. `tienda.html` carga ficha, suscripciones y obligaciones del ID seleccionado. `dm_movimientos.html` fija el personaje activo mediante selector y contexto guardado. Esto respalda la separación de datos en los flujos revisados.

**Límite de UX:** la auditoría confirmó asociación por ID y contexto del personaje seleccionado. No evaluó si cada renglón de obligación muestra por sí solo el nombre del propietario en todas las vistas. Tratar cualquier mejora de etiqueta como una revisión de presentación, no como un error de asociación ya demostrado.

### H.6 Saldo de obligaciones en Tienda y Citizen

El código actual de Citizen suma monto base, mora, cargos de reconexión y cargos adicionales, y resta solo pagos aprobados asociados a los IDs de las obligaciones del personaje activo. Tienda consulta las obligaciones en mora del personaje seleccionado. La actualización de `tienda.html` figura en el commit `6e448d830b688bd8ff3e6a2c63b86ad66230614d`.

La evidencia del corte confirma la asociación del pago de Toques en Supabase y que el código de Citizen contempla pagos aprobados. No se hizo aquí una nueva sesión de navegador autenticada para comparar, campo por campo, los saldos visibles en Tienda y Citizen. Si vuelve a aparecer una diferencia, comparar el mismo personaje, la misma obligación y el estado del pago antes de cambiar código.

## I. Revisión de prioridades anteriores

### I.1 Cerradas o verificadas desde el checkpoint anterior

- Recuperación básica del registro global de movimientos y del selector de personajes.
- Integración del flujo DM para activar servicios/vivienda y registrar variables/eventos mediante la acción visible acordada.
- Permitir saldo negativo para cargos de activación iniciados por DM, con migración aplicada.
- Cancelación de Reserva por inflación, conservando las obligaciones e historial existentes.
- Auditoría de asociación por personaje de las obligaciones de Toques, Cyanura e Inesa y del pago aprobado de 95 CORPOS.

### I.2 Pendientes que requieren una verificación dirigida antes de marcarse cerrados

1. **Bandeja global de gastos variables del Arquitecto:** comprobar en la vista publicada que una solicitud de otro personaje se carga, se identifica con el propietario correcto y puede aprobarse o rechazarse por su flujo existente. No generar cargos reales de juego para probarlo; usar una solicitud ya existente o revisar código/consultas en modo lectura.
2. **Propietario visible en obligaciones:** comprobar si el contexto de personaje activo basta para que el jugador identifique el dueño de cada renglón. No se detectó mezcla de datos; la pregunta pendiente es solo de claridad visual.
3. **Persistencia de navegación después de operar:** el documento base la marcó como pendiente, pero este checkpoint no volvió a probar recargas, submenús y posición de página. No declararla cerrada ni pedir repetirla sin una operación real o evidencia nueva.
4. **Seguridad:** se mantienen los límites de evidencia de la sección 5. No hay un inventario exhaustivo nuevo de funciones ni un cierre documentado de advertencias del asesor.

### I.3 Condición de los cargos periódicos

El usuario confirmó que el cobro recurrente funciona y que los siguientes ciclos dependen del paso del tiempo. No programar pruebas que creen cobros adicionales. Revisar solo cuando llegue el ciclo siguiente o aparezca un fallo nuevo en el historial.

## J. Próximo paso recomendado

La próxima revisión concreta es una inspección de solo lectura de la **bandeja global de gastos variables del Arquitecto**, enfocada en la atribución al personaje propietario y en la ruta de resolución. Evitar generar nuevas solicitudes o cargos de prueba si ya existe una solicitud utilizable.

Si esa revisión no encuentra un fallo, registrar la bandeja como verificada y continuar con la revisión de claridad del propietario en obligaciones. No repetir la auditoría de asociación ya completada ni pedir al usuario que vuelva a cancelar Reserva por inflación o a ejecutar el pago de 95 CORPOS.

## K. Historial documental actualizado

| Versión | Fecha | Cambio |
|---|---|---|
| 1.0 | 15 dic 2026 | Consolidación original de avances, auditorías, decisiones, incidentes y prioridades recuperadas de las sesiones del 9–15 dic 2026. |
| 1.1 | 20 dic 2026 | Integración del contexto de Consola DM, capturas de organización y ruta inicial de reorganización. |
| 1.2 | 23 dic 2026 | Registro de verificación básica del movimiento global, migraciones de cargos DM y saldo negativo, cancelación de Reserva por inflación, commits recientes y auditoría de obligaciones/pagos por personaje. |
| 1.3 | 23 dic 2026 | Revisión del historial del proyecto y actualización del corte de migraciones: se confirma que la reconciliación ya existía; se contrasta su rama histórica con el estado actual de `main` y las 36 migraciones aplicadas. |
| 1.4 | 27 dic 2026 | Cierre de verificación de las reglas de mora/reactivación/gastos variables y de la persistencia del contexto y la navegación de la consola DM. Se registran evidencias y pendientes globales concretos, sin ejecutar cobros ni migraciones. |
| 1.5 | 27 dic 2026 | Revisión de solo lectura de la bandeja de variables, clasificación de CogniCard/Neurodanzas en Supabase, estado actual de migraciones y avisos de seguridad/rendimiento. Sin cobros, escrituras ni cambios de permisos. |

---

## L. ACTUALIZACIÓN DE RECONCILIACIÓN DE MIGRACIONES — 23 DICIEMBRE 2026

### L.1 Trabajo histórico ya realizado

La reconciliación **no comienza desde cero**. El historial del proyecto confirma que el 13 de diciembre se compararon 28 versiones aplicadas en Supabase con 32 archivos de la rama `reconciliar-migraciones-supabase-2026-12`. El informe quedó integrado en `main` como `docs/supabase-reconciliacion-2026-12.md` (commit `76674b8`, posteriormente visible en `main`). El documento registra 25 coincidencias exactas, siete archivos sin versión exacta y tres registros sin archivo homónimo.

La integración a `main` fue documental y selectiva. La rama de reconciliación se dejó sin fusionar porque contenía cambios adicionales. Por tanto, que un SQL no esté hoy en `main/supabase/migrations` **no significa que nunca se hubiera recuperado ni que falte en la rama histórica**.

### L.2 Corte actual observado

Consulta de solo lectura realizada el 23 dic 2026:

- Supabase registra **36 migraciones aplicadas**.
- `main/supabase/migrations` contiene **25 archivos SQL**.
- **17** coinciden exactamente por versión y nombre.
- **4** tienen tema/nombre funcional relacionado, pero distinta versión; su identidad SQL no se da por confirmada:
  - Supabase `20261122190449` ↔ archivo `20261122184018_night_xity_dm_catalog_purchases.sql`.
  - Supabase `20261122200905` ↔ archivo `20261122193000_night_xity_citizen_identity_autosave.sql`.
  - Supabase `20261213220408` ↔ archivo `20261213220000_validar_identidad_ciudadano.sql`.
  - Supabase `20261213232035` ↔ archivo `20261213230000_limitar_tres_personajes_por_jugador.sql`.

Las dos diferencias de noviembre ya estaban anotadas en el informe histórico. Las de diciembre pertenecen al corte posterior.

### L.3 Archivos ausentes de `main` y fuentes localizadas

De las 15 migraciones aplicadas que no tienen archivo homónimo en la carpeta actual de `main`, se verificaron **13 archivos en la rama histórica** `reconciliar-migraciones-supabase-2026-12`:

- `20261109001732_housing_individual_42_day_billing_cycle.sql`
- `20261109002610_housing_billing_next_due_from_previous_due.sql`
- `20261109021210_player_self_registration.sql`
- `20261122175231_night_xity_ficha_skills_alias_contacts_portrait.sql`
- `20261203211219_restrict_mora_liquidation_to_dm.sql`
- `20261203225758_create_moras_obligaciones_history.sql`
- `20261203225936_create_pagos_obligaciones_ledger.sql`
- `20261204031603_add_obligation_payment_workflows.sql`
- `20261204032615_create_apply_compound_obligation_mora.sql`
- `20261204032750_integrate_compound_mora_and_keep_services_active.sql`
- `20261204033208_ajustar_reactivacion_sin_nueva_cuota_y_con_pagos_parciales.sql`
- `20261204042320_eventos_crear_obligacion_21_dias.sql`
- `20261204042342_procesar_mora_eventos_ciclo_21_dias.sql`

Esto no autoriza a fusionar esa rama ni a volver a ejecutar esos SQL. La reconciliación histórica ya indicó que una versión aplicada no se debe ejecutar de nuevo solo para hacer coincidir nombres.

Las **dos** fuentes que no se encontraron en esa rama son:

1. `20261210195601_gestionar_objetos_manuales_economia_y_categoria.sql`: su ausencia ya estaba documentada en el informe del 13 de diciembre; el original histórico no fue localizado.
2. `20261215013053_retiro_directo_conservando_datos_economicos.sql`: migración aplicada después del corte histórico; su fuente no aparece en `main` ni en la rama histórica consultada.

### L.4 Archivos presentes en `main` sin versión aplicada homónima

El inventario actual deja cuatro archivos de `main` sin una versión exacta en la lista aplicada:

- `20261104120000_add_inventory_detail_to_purchase.sql`
- `20261105215839_add_living_cost_housing.sql`
- `20261122200000_night_xity_dm_character_management.sql`
- `20261122210000_night_xity_player_group_living_cost_activation.sql`

La reconciliación del 13 de diciembre ya había clasificado los archivos de inventario, vivienda y administración de personajes como funcionalidad existente/evolucionada, sin tratarlos como migraciones pendientes. No ejecutar estos archivos por estar presentes en GitHub.

### L.5 Dictamen y siguiente acción

- La reconciliación histórica **ya estaba hecha** y se integró como documento en `main`; no se debe repetir ni crear un registro paralelo.
- El documento histórico de GitHub conserva el corte del 13 de diciembre y debe seguir leyéndose como registro de ese momento, no como inventario actual.
- La diferencia actual se registra como un **nuevo corte**: 36 aplicadas, 25 archivos en `main`, 17 coincidencias exactas, cuatro pares con versión distinta, 13 fuentes antiguas localizadas en la rama de reconciliación y dos SQL históricos que siguen sin localizarse.
- Este corte ya quedó añadido a la copia local de este documento de control como sección L. El informe de GitHub conserva el corte histórico del 13 de diciembre. Si se actualiza ese informe en GitHub, integrar solo este cambio documental mediante el procedimiento acordado; no fusionar la rama completa, no renombrar versiones para forzar coincidencias y no aplicar migraciones.
- Toda recuperación futura de los dos SQL ausentes requiere una fuente histórica verificable. Una definición reconstruida desde la base viva se debe etiquetar como snapshot, nunca como migración original.

# ACTUALIZACIÓN DE CONTROL — 27 DICIEMBRE 2026

**Versión documental:** 1.4  
**Estado consolidado a:** 27 de diciembre de 2026  
**Alcance:** reglas económicas acordadas; verificación final de navegación y contexto de personaje en la consola DM; identificación de pendientes globales todavía abiertos. Esta actualización no ejecutó cobros, no modificó datos de juego y no aplicó migraciones.

## M. Checkpoint de cierre de fases 1–3

### M.1 Reglas económicas confirmadas

El usuario confirmó como reglas del sistema:

- Mora del **66% por cada factura vencida**.
- Al reactivar un servicio, se paga deuda, mora y reconexión. La cuota normal se cobra en el siguiente ciclo.
- Los gastos variables aprobados se cobran de inmediato, no generan mora y son de un solo cobro por evento.

La revisión de solo lectura del flujo y las funciones disponibles confirmó la correspondencia general con estas reglas: la mora se procesa por obligación/ciclo; la reactivación no incorpora la cuota regular al cargo de reactivación y programa el siguiente ciclo; los gastos variables aprobados registran un cargo inmediato sin crear una obligación periódica. Se conserva la restricción de no volver a aplicar mora al mismo ciclo. No se editaron funciones SQL ni se ejecutaron operaciones económicas durante esta revisión.

### M.2 Contexto y navegación de la consola DM

**Estado: VERIFICADO EN LA VISTA PUBLICADA POR CAPTURAS DEL USUARIO.**

- La consola usa un selector central de personaje para el contexto activo.
- Se retiró el selector duplicado de la sección de costos de vida; esa sección muestra el personaje del contexto central.
- Al cambiar de personaje, la restauración espera a que la herramienta se encuentre cargada en el espacio de trabajo antes de reabrirla. También restaura detalles abiertos y posición de desplazamiento.
- La captura de la vista de costos de vida para Huitla coche muestra el panel abierto y el contexto de Huitla.
- La captura posterior para Juanelo muestra el mismo panel abierto y el contexto actualizado a Juanelo.
- Las solicitudes de pago y los pagos directos siguen presentando el personaje y la obligación afectados y conservan sus RPC/validaciones. No se hicieron aprobaciones ni pagos reales como parte de esta fase.

No reabrir el cambio de contexto salvo que aparezca una captura o fallo nuevo que demuestre que el panel no se conserva o que el contexto no coincide con el personaje visible.

### M.3 Estado global al corte

**Cerrado o verificado en el alcance de este checkpoint:**

- Reglas económicas de mora, reactivación y gastos variables confirmadas y cotejadas con la implementación disponible.
- Contexto compartido de personaje y restauración del panel de costos de vida comprobados visualmente.
- Reubicación de Neurodanza a Programas visible en Citizen para una ficha que la posee; la ficha de Huitla muestra cero programas. Esto confirma la clasificación/posesión mostrada en esas capturas, no una auditoría integral de todos los personajes ni de cada fila de inventario.
- Los flujos y migraciones previamente registrados en las secciones H y L conservan su estado histórico. Esta actualización no vuelve a ejecutarlos ni afirma pruebas nuevas sobre ellos.

**Pendientes concretos que siguen abiertos:**

1. Verificar en la bandeja global de variables una solicitud existente de otro personaje: propietario correcto y opciones de aprobar/rechazar visibles. No crear ni aprobar solicitudes para probar.
2. Revisar si el propietario queda suficientemente claro en cada renglón de obligaciones para la persona que lo consulta. La separación por personaje ya fue verificada en el checkpoint previo; esta es una comprobación de claridad visual.
3. Cerrar el registro de seguridad pendiente de la sección 5: delimitar funciones/RPC y permisos que fueron revisados, protección de contraseñas filtradas y advertencias que se aceptan o requieren acción. No cambiar ajustes de seguridad sin una decisión explícita.
4. Mantener como pendiente documental no bloqueante la localización de los dos SQL históricos mencionados en L.5. No reconstruirlos como migraciones originales, no ejecutarlos y no fusionar la rama histórica para resolver esta diferencia.

### M.4 Siguiente ruta de cierre

1. Comprobar en modo lectura la bandeja global de variables con una solicitud ya existente, si la hay.
2. Confirmar si el renglón de obligaciones identifica claramente al personaje propietario; solo proponer un ajuste si la vista deja una ambigüedad real.
3. Terminar el registro de seguridad con evidencia actual y alcance explícito.
4. Hacer una pasada final de coherencia entre este documento, los commits publicados y el estado conocido de Supabase. No volver a probar cobros ni ejecutar migraciones ya aplicadas.
5. Emitir el cierre global distinguiendo funciones operativas, verificaciones pendientes y diferencias históricas no bloqueantes. No llamar “terminado por completo” a una auditoría de seguridad si sus puntos de evidencia siguen abiertos.

La recomendación de la sección J corresponde al corte del 23 de diciembre de 2026. Para el siguiente trabajo prevalece esta ruta M.4; las secciones anteriores se conservan como checkpoints históricos y no como una lista acumulativa de tareas vigentes.

# ACTUALIZACIÓN DE CONTROL — 27 DICIEMBRE 2026 (CORTE GLOBAL)

**Versión documental:** 1.5  
**Estado consolidado a:** 27 de diciembre de 2026  
**Alcance:** cierre de revisión de la bandeja de gastos variables, clasificación del inventario en Supabase, privilegios de funciones y avisos actuales. Todo el trabajo de esta actualización fue de lectura; no se ejecutaron cobros, no se insertaron solicitudes, no se cambiaron permisos y no se aplicaron migraciones.

## N. Verificación final de implementación y pendientes globales

### N.1 Clasificación de CogniCard y Neurodanzas

**Estado: VERIFICADO EN SUPABASE.**

La migración versionada `20261224000000_reclasificar_neurodanza_cognicards_a_programas.sql` contiene los identificadores `IMP-0007`, `IMP-0028` y `IMP-0029`. La consulta actual de solo lectura a `catalogo_productos` encontró:

| ID | Producto | Categoría actual |
|---|---|---|
| IMP-0007 | CogniCard™ | Programas |
| IMP-0028 | Neurodanza de Estudio | Programas |
| IMP-0029 | Neurodanzas Ilegales | Programas |

En las 26 fichas activas consultadas:
- 0 conservan esos identificadores dentro de `ficha.inventario.implantes`.
- 8 fichas tienen al menos uno de esos identificadores dentro de `ficha.inventario.programas`.

Las capturas del usuario también muestran Neurodanza dentro de Programas en Citizen. El cambio de datos queda verificado en los tres niveles consultados: catálogo, inventario por ficha y presentación de Citizen.

**Registro de migraciones:** Supabase conserva 36 migraciones aplicadas en su historial y no muestra la versión `20261224000000`. El usuario ejecutó el SQL en el editor de Supabase y la consulta actual confirma el estado resultante. No volver a ejecutar el archivo por rutina ni modificar manualmente el historial. La discrepancia de registro no cambia la clasificación ya verificada.

### N.2 Bandeja global de gastos variables y propietario

**Estado: CÓDIGO Y REGLA BACKEND REVISADOS; SIN SOLICITUD PARA PRUEBA VISUAL COMPLETA.**

- La página DM consulta solicitudes pendientes de tipo variable para todos los personajes activos, ordenadas por fecha y con límite de 50.
- Cada tarjeta usa el personaje asociado a `personaje_id`, identifica el gasto, muestra fecha e importe y ofrece APROBAR o RECHAZAR.
- Aprobar llama a `resolver_solicitud_variable`, que delega en `_resolver_solicitud_gasto`. La función central valida sesión/rol de DM y estado pendiente.
- Para tipo variable, la función registra el egreso en el libro económico y no crea una obligación periódica. El comportamiento corresponde a la regla acordada de cobro inmediato, sin mora y por evento.
- Una consulta actual de solo lectura encontró **cero solicitudes variables pendientes**. No se creó ninguna solicitud artificial ni se aprobó un cargo para probar la interfaz.

La falta de una solicitud pendiente impide confirmar en esta fecha una interacción visual con tarjeta real, pero no deja una función sin implementar ni una solicitud esperando resolución. Reabrir solo cuando exista una solicitud real y haya un fallo concreto.

La lista de pagos directos globales también muestra propietario, obligación y saldo. El contexto del personaje activo se conserva en las capturas de costos de vida de Huitla coche y Juanelo.

### N.3 Seguridad y rendimiento: estado actual de Supabase

La lectura actual de los avisos del proyecto devuelve **seis hallazgos**, todos con nivel warning o info; no se reportó un hallazgo crítico:

| Aviso | Categoría | Cantidad actual | Estado |
|---|---|---:|---|
| Protección contra contraseñas filtradas desactivada | Seguridad | 1 | Ajuste de Auth pendiente de decisión. |
| Funciones SECURITY DEFINER ejecutables por authenticated | Seguridad | 41 | El aviso requiere inventario individual antes de aceptar o cambiar grants. |
| Auth RLS initplan | Rendimiento | 2 | Advertencia de rendimiento; sin fallo funcional demostrado. |
| Índice duplicado | Rendimiento | 1 | Advertencia de rendimiento; revisar antes de eliminar. |
| Políticas permisivas múltiples | Rendimiento | 5 | Advertencia; no equivale por sí sola a exposición. |
| Llaves foráneas sin índice | Rendimiento | 15 | Advertencia de rendimiento; no equivale por sí sola a corrupción. |

Lectura de permisos actuales:
- 41 funciones SECURITY DEFINER públicas permiten ejecución a `authenticated`.
- 0 funciones SECURITY DEFINER públicas permiten ejecución a `anon`.
- Las 2 funciones ejecutables por `anon` son funciones de trigger, no SECURITY DEFINER.

En las funciones centrales inspeccionadas, las operaciones privilegiadas comprueban sesión y rol de DM directamente o delegan en una función central que lo comprueba. Esto incluye activación de costos por DM, pago directo DM y resolución de solicitudes variables. Esa inspección **no sustituye** un inventario y revisión de cada una de las 41 funciones; no revocar permisos en bloque ni declarar cerrada toda la auditoría de seguridad con esta muestra.

La protección contra contraseñas filtradas sigue desactivada. Activarla es la recomendación de seguridad pendiente; debe registrarse como decisión de configuración antes de dar por cerrada esa parte. No se cambió Auth durante esta sesión.

### N.4 Qué queda y qué no bloquea el cierre funcional

**No queda pendiente una corrección funcional demostrada** en los flujos revisados de vivienda/costos, selección de personaje DM, pagos directos, reglas económicas ni clasificación de CogniCard/Neurodanza. No se encontraron solicitudes variables pendientes para procesar.

**Pendientes de gobernanza y seguridad:**
1. Decidir si se activa la protección contra contraseñas filtradas.
2. Completar o aceptar documentadamente el inventario de las 41 funciones SECURITY DEFINER con acceso authenticated. No se requiere revocar en bloque: separar funciones administrativas con guardia interna, funciones de jugador con validación de propietario y helpers/funciones de trigger.
3. Resolver o aceptar documentadamente los avisos de rendimiento de la tabla N.3, empezando por examinar su impacto. No borrar índices ni alterar políticas solo para hacer desaparecer el aviso.
4. Mantener en la lista histórica la diferencia entre el SQL de reclasificación ejecutado desde el editor y las 36 migraciones registradas. No ejecutarlo de nuevo por rutina.

**Criterio de cierre:** el sistema funcional puede considerarse cerrado en los flujos confirmados; el proyecto solo puede llamarse completamente cerrado, incluyendo seguridad, después de decidir la protección de contraseñas y documentar el alcance de los 41 avisos SECURITY DEFINER. Los avisos de rendimiento y la falta de una solicitud variable pendiente se mantienen como límites documentados, no como fallos funcionales demostrados.



---

NIGHT XITY — CIERRE DE REVISIÓN DE SEGURIDAD (APÉNDICE A CONTROL 1.5)
Fecha: 27 de diciembre de 2026
Proyecto Supabase: mxolzgerwrzeqcfmsxaa
Alcance: solo lectura. No se cambiaron funciones, permisos, migraciones ni ajustes de Auth.

1. Funciones SECURITY DEFINER y alcance del aviso

La consulta actual encontró 55 funciones SECURITY DEFINER en el esquema public. De ellas, 41 permiten EXECUTE al rol authenticated, que es el alcance exacto del aviso del linter; ninguna permite EXECUTE a anon. Las 14 restantes no son invocables por authenticated. Las funciones internas de trigger y servicio no se confundieron con RPC públicas.

Se inspeccionaron las definiciones y las condiciones de acceso de las 41 funciones del aviso. Las rutas se agrupan así:
- Funciones de Arquitecto/DM: verifican sesión y rol DM dentro de la función, normalmente mediante auth.uid() y es_dm() o comprobación equivalente del perfil.
- Funciones de jugador: verifican sesión, rol de jugador y/o que el personaje o suscripción esté asociado a la cuenta que llama.
- Cuatro funciones sin comprobación de sesión propia: activar_vivienda_predeterminada delega en activar_servicio_gasto, que valida la asignación; resolver_solicitud_evento y resolver_solicitud_variable delegan en _resolver_solicitud_gasto, que valida sesión y DM; proximo_cobro_vivienda solo calcula una fecha y no modifica datos.

Las funciones inspeccionadas tienen search_path fijado: 53 usan search_path vacío, una usa pg_catalog y una usa public. realizar_compra usa public, pero no concede EXECUTE a authenticated ni a anon en el estado actual. No se encontró una función SECURITY DEFINER expuesta a anon.

Conclusión del aviso: los 41 RPC están expuestos intencionalmente a sesiones autenticadas y se apoyan en controles internos de DM, rol o propiedad, o en delegación a una función central protegida. El linter detecta el patrón SECURITY DEFINER accesible a authenticated, no demuestra por sí solo una vulnerabilidad. No revocar EXECUTE en bloque: eso rompería los flujos del sitio. Esta es una inspección estática de definiciones y permisos, no una prueba de penetración ni una garantía contra todos los errores de lógica.

2. Protección frente a contraseñas filtradas

Supabase reporta que la protección contra contraseñas filtradas está desactivada. No existe en las herramientas disponibles una operación para cambiar este ajuste de Auth, y no se modificó desde la sesión. Queda una decisión de configuración: activarla en Supabase Auth. Al activarla, Auth rechazará contraseñas conocidas como comprometidas en los flujos de alta/cambio/reset que correspondan. Hasta que el propietario la active, este aviso sigue abierto.

3. Estado de cierre

- El inventario de permisos que originan el aviso de 41 funciones quedó realizado en lectura y documentado arriba.
- No se recomienda quitar permisos masivamente; no se observó ejecución para anon.
- La protección contra contraseñas filtradas continúa pendiente de activación manual en Supabase Auth.
- Los avisos de rendimiento (2 initplan de RLS, 1 índice duplicado, 5 políticas permisivas múltiples y 15 llaves foráneas sin índice) no fueron modificados. Requieren análisis de impacto separado antes de cualquier cambio.
- No se ejecutaron cobros, no se crearon solicitudes y no se aplicaron SQL ni migraciones.

Referencias:
- Supabase Password Security: https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection
- Supabase Database Linter, aviso authenticated SECURITY DEFINER: https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable


---

# ACTUALIZACIÓN DE CIERRE — 27 DICIEMBRE 2026 (VERSIÓN 1.7)

## O. Security Advisor y rendimiento: resolución del alcance

### O.1 Protección de contraseñas filtradas

El usuario abrió Supabase → Advisors → Security Advisor, seleccionó Warnings y exportó el resultado. El análisis reporta 42 advertencias: 41 avisos `authenticated_security_definer_function_executable` y 1 aviso `auth_leaked_password_protection`.

En la pantalla de Auth → Email Provider, el interruptor “Prevent use of leaked passwords” aparece verde. Aun así, el Advisor exportado sigue reportando la protección como desactivada. El encabezado del proyecto muestra plan FREE y el control indica que la función solo está disponible en Pro y superiores. Por lo tanto, no se declara habilitada ni se considera resuelto el aviso basándose solo en el color del interruptor.

**Decisión del usuario:** no subir de plan solo para eliminar este aviso; se acepta y documenta como limitación del plan Free. No volver a cambiar el interruptor ni los demás parámetros de contraseña por este motivo. No se cambió Auth desde SQL ni desde herramientas.

### O.2 Avisos de SECURITY DEFINER

Los 41 avisos son las mismas funciones ya inventariadas en N.3 y en el apéndice de seguridad. La inspección de permisos confirma 0 funciones SECURITY DEFINER ejecutables por `anon`. Las 41 llamadas desde `authenticated` tienen guardas internas de sesión, rol o propiedad, o delegan en funciones centrales protegidas; el helper de fecha es de solo cálculo. El aviso de lint se conserva como observación de patrón, no como vulnerabilidad demostrada. No revocar permisos en bloque.

### O.3 Evaluación de los avisos de rendimiento

No se aplicaron cambios. La lectura actual identificó:

- **2 Auth RLS initplan:** las políticas de lectura de `solicitudes_gastos_vida` y `suscripciones_gastos_vida` llaman `auth.uid()`/`es_dm()` en la condición. El linter sugiere envolver funciones de sesión en una subconsulta escalar. Es una optimización de evaluación, no una corrección de autorización demostrada.
- **1 índice duplicado en `asignaciones`:** `asignaciones_personaje_unico` repite el índice único por `personaje_id` que ya respalda la restricción `asignaciones_personaje_id_key`. El duplicado independiente no respalda una restricción. Puede evaluarse su retiro en una fase de mantenimiento, pero no es necesario para el cierre funcional.
- **5 avisos de políticas permisivas múltiples:** tres combinan lectura pública de catálogo/parámetros con administración DM; dos son lecturas en `nominas_jugadores` y `pagos_dm`, donde la política “propietario o DM” ya incluye al DM y se superpone con otra política “solo DM”. La superposición es redundante en esos dos casos, pero no demuestra exposición no autorizada. No se consolidaron políticas.
- **15 llaves foráneas sin índice de cobertura:** recomendación general de rendimiento. No se observó evidencia de lentitud ni se realizaron cambios de índices.

Estas optimizaciones no bloquean el cierre de los flujos funcionales confirmados. Cualquier ajuste futuro debe prepararse como cambio acotado, revisar la intención de RLS y validar el flujo afectado antes de ejecutarlo en producción.

## O.4 Mapa final de acción

**Cerrado / verificado:** reglas económicas acordadas; flujos de vivienda y gastos revisados; contexto de personaje en la consola DM; clasificación de CogniCard y Neurodanzas en Programas; inventario estático de las 41 funciones del aviso; control técnico 1.7 actualizado.

**Aceptado como limitación, no como tarea pendiente del código:** protección contra contraseñas filtradas no habilitada en el plan Free. El usuario decidió no subir de plan solo para este aviso.

**Avisos no bloqueantes, sin cambios:** 41 avisos del patrón SECURITY DEFINER; 2 optimizaciones RLS; un índice duplicado; 5 superposiciones de políticas; 15 índices potenciales para llaves foráneas.

**No ejecutar:** revocaciones masivas de funciones, alteraciones de RLS o eliminación de índices solo para reducir el contador del Advisor. No volver a ejecutar la migración histórica de clasificación de productos.

**Cierre:** con la decisión de mantener el plan Free y aceptar esa limitación, no queda una corrección funcional demostrada pendiente en el alcance revisado. Los avisos restantes son patrones de lint/optimizaciones documentados; no requieren acción para considerar cerrado el proyecto funcional. Toda ampliación futura será una mejora nueva y no una reapertura automática de estos temas.


---

# ACTUALIZACIÓN DE CONTROL — 27 DICIEMBRE 2026 (VERSIÓN 1.8)

Esta actualización incorpora la regla confirmada de mora por cada plazo vencido y los resultados de las verificaciones de mora y autorización DM de viviendas.

## P.1 Fase 1 — mora por ciclo: confirmada según aclaración del usuario

El usuario confirmó la regla acordada: se aplica 66% en cada nuevo plazo vencido sobre el saldo que queda pendiente. Ejemplo: 100.00 CORPOS pasa a 166.00 en el primer plazo vencido y a 275.56 en el segundo (166.00 × 1.66).

La lectura de `procesar_cobros_periodicos()` coincide con la regla. Para una obligación abierta, procesa los ciclos vencidos en orden y llama a `aplicar_mora_obligacion()` para cada fecha de ciclo. Esa función calcula 66% del saldo actual incluyendo la mora acumulada y restando pagos aprobados. La restricción `(obligacion_id, ciclo_mora_en)` evita registrar dos veces la misma fecha de ciclo, y permite el siguiente recargo al llegar al siguiente plazo.

La consulta de solo lectura encontró obligaciones con 2 a 6 ciclos de mora registrados; este patrón es compatible con la regla confirmada. No es evidencia de duplicación dentro de un mismo ciclo. El job `cron.job` número 1 está activo con calendario `0 14 * * *` y comando `select public.procesar_cobros_vivienda();`; la función delega en el procesador periódico. No se ejecutó el job ni se generaron cargos durante la auditoría.

**Estado:** fase 1 verificada según la regla aclarada por el usuario. El cálculo de ejemplo se comprobó sin modificar datos. No pausar el job por esta causa.

## P.2 Fase 3 — excepciones VIV-001/VIV-002: verificada

La consulta actual encontró seis personajes asignados con vivienda activa VIV-001 o VIV-002. Cinco tienen una solicitud de `cambio_vivienda` con estado `aprobada`, revisada por un perfil con rol `dm`. La sexta, Juanelo, tiene `activado_por` asociado a un perfil con rol `dm`. Las dos filas adicionales con VIV-001 corresponden a PNJ sin asignación de jugador y no forman parte de las seis excepciones del mapa.

**Estado:** la autorización DM para las seis excepciones queda confirmada en los registros actuales. No se cambió ninguna vivienda ni se generó cargo.

## P.3 Estado corregido del cierre global

- Fase 1: verificada; la mora del 66% en cada nuevo plazo vencido y sobre saldo pendiente coincide con la regla confirmada.
- Fase 2: contexto compartido del personaje y los flujos revisados confirmados. La interacción visual de una tarjeta variable real no pudo repetirse porque no había una solicitud pendiente; no crear datos para probar.
- Fase 3: verificada; las seis excepciones tienen registro de autorización DM.
- Fase 4: revisión documentada; protección contra contraseñas filtradas aceptada como limitación del plan Free. El Advisor conserva sus 42 avisos (41 SECURITY DEFINER y 1 Auth); no revocar permisos en bloque.
- Fase 5: checkpoint 1.7 publicado; la reclasificación manual permanece documentada y no debe repetirse.





**Criterio de cierre:** al publicar este corte, las cinco fases quedan verificadas al alcance de la evidencia disponible y no queda una corrección funcional conocida pendiente. Los límites aceptados son: el Advisor conserva el aviso de contraseñas filtradas por el plan Free; la interfaz de una solicitud variable real se confirmará cuando haya una pendiente; y las recomendaciones de rendimiento no se cambian sin una necesidad demostrada. Ninguno requiere reabrir los flujos ya confirmados.
