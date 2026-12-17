NIGHT XITY — DOCUMENTO DE CONTROL TÉCNICO
Versión: 1.0
Corte documental: 15 de diciembre de 2026
Proyecto: Cyberpunk programación / Night Xity
Repositorio único: Femistri/night-xity
Supabase: mxolzgerwrzeqcfmsxaa

0. Propósito y regla principal
Este documento es la memoria operativa del proyecto. Su objetivo es evitar que se repitan auditorías, pruebas, conciliaciones o decisiones ya realizadas.

Regla de continuidad: antes de proponer una tarea, consultar este documento y el último checkpoint verificable. No volver a abrir un tema marcado como CERRADO salvo que:

exista un fallo nuevo reproducible;
un cambio posterior pueda haber afectado esa funcionalidad; o
el usuario solicite expresamente una nueva revisión.
No convertir automáticamente una recomendación genérica de buenas prácticas en una tarea pendiente.

Estados usados
CERRADO / PROBADO: existe evidencia de que se implementó y se probó.
IMPLEMENTADO / VERIFICACIÓN PENDIENTE: existe en el sistema, pero no hay evidencia suficiente de la prueba final.
EN CURSO: trabajo iniciado que no debe darse por terminado.
PENDIENTE REAL: falta una función, integración o decisión concreta.
MEJORA FUTURA: no bloquea el funcionamiento actual.
NO REABRIR: el usuario ya aceptó el resultado o excluyó expresamente el tema.
1. Arquitectura y límites del proyecto
Frontend: páginas HTML/JavaScript publicadas mediante GitHub Pages.
Backend: Supabase Auth, PostgreSQL, RLS y funciones RPC.
Repositorio: Femistri/night-xity.
Proyecto Supabase: mxolzgerwrzeqcfmsxaa.
No mezclar este proyecto con Nahual ni con otros repositorios.
No suponer que una función está publicada solo porque se haya generado un archivo.
Distinguir siempre entre:
cambio guardado en GitHub;
migración aplicada en Supabase;
cambio visible en GitHub Pages;
prueba funcional realizada.
2. Protocolo de trabajo obligatorio
El usuario no programa y requiere instrucciones concretas, una por una.

Secuencia: una fase → una función → un cambio → commit → verificación → siguiente cambio.

Antes de cada modificación:

Confirmar repositorio Femistri/night-xity.
Confirmar rama y último commit.
Confirmar archivo exacto y versión/blob.
Revisar la función o bloque específico que se va a cambiar.
Explicar qué se modificará y qué no se tocará.
Después:

Guardar el cambio en GitHub.
Si afecta Supabase, aplicar una migración nueva y documentarla; nunca volver a ejecutar una migración aplicada.
Verificar el resultado real.
Registrar commit, migración y prueba en este documento.
No repetir procesos ya cerrados. No pedir al usuario que vuelva a ejecutar pruebas que ya documentó, salvo que haya una razón concreta.

3. Hitos y checkpoints registrados
Fecha	Hito	Evidencia / resultado
Septiembre 2026	Motor Económico v1	motor_economico_night_xity_v1.js; crearEstadoInicial() y registrarCompra()
Septiembre 2026	Checkpoint de desarrollo	Commit 33274fb72fb80b5c23a08bf87218314658c18bd7
9 dic 2026	Conciliación de catálogo	Cerrada; ver sección 5.
13 dic 2026	Reconciliación de migraciones	28 versiones Supabase, 32 SQL en rama, 25 coincidencias exactas por versión, 7 archivos sin versión exacta, 3 registros sin archivo homónimo
13 dic 2026	Auditoría preliminar de seguridad	16/16 tablas base con RLS; se inició revisión de permisos y funciones
13 dic 2026	Error de SQL al editar gestionar_objetos_manuales	Error 42601 por secuencias literales \n pegadas en el SQL; no confundir intento fallido con migración aplicada
13 dic 2026	Revisión de seguridad posterior	El usuario pidió terminar seguridad cuanto antes y no repetir fases 2/3
13 dic 2026	Rama de reconciliación	reconciliar-migraciones-supabase-2026-12; los cortes de auditoría documentaron distintos estados/commits; no fusionar en bloque sin verificación
15 dic 2026	Retiro de personajes DM	Commit en main f4d1a8e según captura
15 dic 2026	RPC retiro directo	Migración Supabase 20261215005627_retirar_personajes_asignados_dm aplicada y permisos comprobados
15 dic 2026	Prueba Inesa	Retiro y reasignación exitosos; ficha y saldo conservados
Advertencia de historial: los informes del 13 de diciembre registran distintos cortes de reconciliación. El documento del 20:01 indica último commit observado 57b0b0797774159e5c4fabddc5a13ab0c4a0cab1; el corte anterior documentaba e89f79a.... No usar esos datos como estado actual de main. Verificar la rama/commit solo cuando se vaya a hacer una operación Git.

4. Funcionalidades ya trabajadas y que NO deben volver a plantearse como pendientes generales
4.1 Citizen / identidad y ficha
Estado: CERRADO en la revisión funcional anterior.

Identidad del ciudadano y guardado automático.
Clases.
Puntos de alma.
Trasfondo / tara sintética.
Talentos.
Manías, fobias y adicciones.
Implantes y programas.
Armas y equipo.
Estructura de ficha y conexión con Citizen.
No reabrir la construcción de identidad, clases, talentos, manías, fobias, adicciones, implantes, programas o armas como si no existieran. Si se requiere una mejora concreta de experiencia de jugador, tratarla como mejora UX separada.

4.2 Catálogo de inventario
Estado: CERRADO — 9 de diciembre de 2026. NO REABRIR.

JSON maestro: 175 registros.
17 filas vacías excluidas.
Supabase: 158 registros activos.
151 registros comparados dentro del alcance acordado.
Sin diferencias pendientes que requieran cambios en Supabase.
Casos excluidos expresamente por el usuario siguen excluidos.
Semántica: NULL / JSON null = ilimitado; entero, incluido 0, = existencia finita.
4.3 Economía y flujos ya trabajados
Estado: IMPLEMENTADOS Y PROBADOS EN ITERACIONES PREVIAS. No proponer repetir una auditoría económica integral sin un fallo o cambio concreto.

Compras e inventario.
Existencias.
Gastos de vida.
Vivienda.
Obligaciones.
Pagos parciales y registro de pagos.
Historial de movimientos.
Mora compuesta del 66%.
Reactivación sin nueva cuota.
Eventos y sus obligaciones.
Nóminas / operaciones DM.
Separación de ciclos: vivienda 42 días; obligaciones y eventos 21 días.
Reglas funcionales documentadas:

Las solicitudes de pago pueden ser parciales.
La aprobación/rechazo corresponde al Arquitecto.
Los pagos aprobados se registran en historial y movimientos.
La obligación queda liquidada cuando el saldo llega a cero.
Si no hay saldo suficiente, la deuda permanece pendiente.
La reactivación revisada usa nueva_cuota = 0.
La mora identificada es 66% sobre saldo pendiente calculado.
4.4 Gestión de personajes
Estado: CERRADO / PROBADO en diciembre 2026.

Crear PNJ.
Renombrar personajes sin asignación.
Archivar fichas conservando historial.
Asignación y selección de personajes.
Límite máximo de tres personajes por cuenta, aplicado en Supabase.
Funciones crear_personaje_jugador(text,text) y gestionar_mis_personajes(text,uuid) con bloqueo de fila del perfil (FOR UPDATE) y validación de rol jugador.
Selección y liberación sujetas al límite de tres.
4.5 Retiro directo y reasignación (15 dic 2026)
Estado: CERRADO / PROBADO. NO REABRIR.

RPC: public.retirar_personaje_jugador_dm(uuid).
Migración Supabase: 20261215005627_retirar_personajes_asignados_dm.
Exige sesión autenticada y rol Arquitecto (public.es_dm()).
Bloquea la fila de personaje y asignación.
Rechaza PNJ y personaje no asignado.
Elimina solo la fila de asignaciones.
Conserva ficha, servicios, obligaciones, pagos e historial.
EXECUTE: revocado a PUBLIC y anon; concedido a authenticated.
Verificación de permisos: function_exists=true, authenticated_can_execute=true, anon_can_execute=false, public_can_execute=false.
UI citizen.html: botón RETIRAR DE CUENTA para personaje asignado a jugador, con confirmación y recarga de lista.
Commit observado en captura: f4d1a8e (citizen_dm_retiro).
SQL guardado en GitHub: supabase/migrations/20261215005627_retirar_personajes_asignados_dm.sql.
Prueba real: Inesa fue retirada, reapareció en fichas disponibles, el jugador la eligió, la cuenta pasó de 2/3 a 3/3 y el saldo mostrado fue 1,251 CORPOS. Se confirmó que la asignación se retiró y el saldo/ficha/servicios permanecieron.
En la primera versión la función bloqueaba el retiro por servicios periódicos activos; el usuario eligió RETIRO DIRECTO y se actualizó la función para conservar servicios y datos económicos sin impedir la liberación.
4.6 Consola de Arquitecto y registro global de movimientos (17 dic 2026)
Estado: IMPLEMENTADO EN main / VERIFICACIÓN FUNCIONAL PENDIENTE.

Archivo: dm_movimientos.html. Commit confirmado en main: 0e7c80953f250c64e18509871e3495e80220c0d1 — “Update dm_movimientos.html”. La captura del usuario muestra el archivo en main y el commit abreviado 0e7c809.

Separación de herramientas administrativas:

OBLIGACIONES, PENDIENTES Y MORA abre la vista general de obligaciones.
GESTIÓN GLOBAL DE OBLIGACIONES dirige al tablero global y enfoca el bloque de obligaciones.
SOLICITUDES DE PAGO PENDIENTES abre la vista de solicitudes.
REGISTRAR PAGO DIRECTO abre la vista de pago directo.
Se mantienen accesos separados para gestión de personajes/PNJ, bandeja global de gastos variables, bandeja global de eventos, activación de costos de vida, operaciones de equipo y pagos a jugadores.
Las vistas reutilizan nodos y operaciones originales de Citizen Net; la consola los reubica para evitar duplicar IDs y lógica de negocio. No afirmar que se hayan reescrito o independizado todas las herramientas.
Registro global:

Panel de solo lectura, exclusivo para sesión con rol dm.
Incluye contadores de movimientos, ingresos y egresos.
Incluye búsqueda por personaje/concepto/clave, filtro por tipo y filtro por personaje; contempla personajes archivados en la lista.
Consulta historiales económicos guardados en personajes.ficha->economia->movimientos, operaciones de movimientos_equipo, pagos de pagos_dm y pagos aprobados de pagos_obligaciones.
Ordena los registros por fecha y presenta concepto, personaje, importe, origen y detalle.
El código evita duplicar ciertos pagos DM cuando identifica pago_dm_id en el historial de ficha.
Límites y cautelas:

El commit confirma que el código quedó guardado en GitHub; no demuestra por sí mismo que todas las consultas funcionen en producción.
No hay evidencia todavía de una prueba funcional completa en navegador con sesión Arquitecto y datos reales.
El esquema exacto y los permisos efectivos de las consultas a pagos_dm y pagos_obligaciones deben considerarse pendientes de validación si el panel devuelve errores.
El registro muestra pagos de obligaciones aprobados y operaciones de equipo; no debe describirse como auditoría contable exhaustiva hasta validar cobertura, duplicados y correspondencia de ingresos/egresos.
No se ha aplicado migración Supabase en este cambio.
No volver a reconstruir el panel ni repetir la edición ya confirmada. El siguiente paso es una prueba dirigida del panel publicado y corregir solo el primer fallo reproducible.
Seguridad: lo que ya se revisó el 13 de diciembre
5.1 Auditoría preliminar de estructura
En el corte documental del 13 de diciembre:

16 tablas públicas base revisadas.
16/16 con RLS habilitado.
24 políticas RLS identificadas.
50 funciones públicas; 48 SECURITY DEFINER en el primer corte.
36 advertencias asociadas a SECURITY DEFINER en el primer corte.
Hallazgos de asesoría/índices: 14 llaves foráneas sin índice de cobertura, 2 políticas con advertencias initplan, 5 casos de políticas permisivas múltiples, 1 índice duplicado.
Protección contra contraseñas filtradas deshabilitada en ese corte.
Las advertencias no significan automáticamente que cada función sea vulnerable. Tampoco el hecho de que todas las tablas tengan RLS significa que todos los permisos efectivos sean correctos.

5.2 Resultados posteriores registrados
Un resumen posterior de la sesión indicó:

Las 16 tablas públicas examinadas tenían RLS.
No había escritura directa para anon/authenticated en personajes, perfiles y asignaciones.
ficha_datos_manuales era la excepción identificada con RLS y permisos de escritura sujetos a políticas.
Las funciones revisadas usaban SECURITY DEFINER y search_path restringido, con validaciones de DM/asignación, idempotencia y unicidad en los casos revisados.
La función antigua realizar_compra(uuid,text) no tenía EXECUTE público.
Se identificó que el PR #5 no debía fusionarse completo.
Importante: estos resultados corresponden al resumen disponible de la revisión posterior. No se dispone aquí de un inventario exhaustivo, función por función, con nombres, grants y prueba negativa individual. No afirmar que las 48 funciones quedaron auditadas una por una si no existe ese registro.

5.3 Vulnerabilidad corregida después
Se había identificado riesgo de escritura directa mediante la clave publicable en public.personajes. El estado posterior registrado indica que se retiró la escritura directa a personajes, perfiles y asignaciones para anon/authenticated, trasladando operaciones a RPC autorizadas. No repetir la búsqueda genérica de esta vulnerabilidad como si no se hubiera trabajado. Si se hace una verificación futura, debe ser puntual, posterior a un cambio concreto y registrar grants efectivos por tabla.

5.4 Pendientes de seguridad realmente no documentados como cerrados
No existe evidencia suficiente en el material recuperado para afirmar que se activó la protección contra contraseñas filtradas.
No existe inventario completo que demuestre revisión individual de las 48 funciones SECURITY DEFINER.
No consta cierre técnico de las advertencias de índices, initplan, políticas permisivas e índice duplicado.
La integración/publicación final del trabajo de seguridad y reconciliación no debe asumirse cerrada.
No fusionar PR #5 ni la rama completa de reconciliación sin inspeccionar su contenido y alcance.
6. Experiencia del jugador (prioridad alta del usuario)
El usuario señaló expresamente que la experiencia del jugador es muy importante. Debe ser el principal frente de producto después de respetar lo ya cerrado.

No reconstruir Citizen ni Tienda desde cero. Se debe revisar la experiencia de uso y los huecos concretos que no estén ya implementados.

Flujos que debe poder completar una persona jugadora
Entrar / autenticarse.
Ver sus personajes asignados.
Elegir personaje activo.
Consultar su ficha.
Consultar saldo CORPOS.
Comprar en Tienda.
Consultar inventario.
Consultar servicios y gastos.
Consultar obligaciones e historial.
Enviar solicitudes que requieran autorización del Arquitecto.
Entender claramente qué está activo, pendiente, pagado, rechazado o vencido.
Pendientes funcionales concretos que sí aparecen en el historial
Propietario de obligaciones: se identificó que las obligaciones recurrentes no mostraban claramente qué personaje era su propietario. Esto importa especialmente cuando una cuenta gestiona varios personajes.
Cancelación de gastos recurrentes opcionales: se identificó que solicitudes_gastos_vida contemplaba el tipo desuscripcion, pero no se había localizado una función pública de cancelación. El comportamiento esperado acordado: detener cobros futuros, conservar historial y deudas ya generadas; excluir servicios obligatorios y vivienda de la cancelación ordinaria.
Bandeja global DM de gastos variables: el HTML contiene dm-variable-requests-panel, descrito como bandeja global que reúne solicitudes pendientes de todos los personajes. Confirmar su comportamiento publicado y si resuelve/rechaza correctamente; no volver a diseñar el módulo sin inspeccionar primero lo existente.
Claridad de estado en Citizen/Tienda: revisar etiquetas y navegación para que el jugador entienda qué personaje está activo y a quién corresponde cada gasto/obligación.
Regla para este frente
Primero inspeccionar el flujo ya publicado en citizen.html y tienda.html; después elegir un único problema concreto. No rehacer pruebas de economía ya aceptadas. Las nuevas pruebas deben enfocarse en la UX o en la funcionalidad puntual pendiente.

7. Reconciliación de migraciones: estado documental conocido
Corte del 13 de diciembre, documento actualizado 20:01:

28 versiones en schema_migrations.
32 archivos SQL en supabase/migrations/.
25 coincidencias exactas por versión.
7 archivos sin versión exacta.
3 registros de Supabase sin archivo homónimo: dos con archivos de prefijo distinto y uno sin SQL original localizado.
No asumir que coincidencia por versión equivale a identidad byte por byte.
No ejecutar archivos SQL solo porque no coincidan exactamente con la versión de Supabase.
El SQL original de 20261210195601_gestionar_objetos_manuales_economia_y_categoria no fue localizado como archivo homónimo.
No reconstruir snapshots y presentarlos como SQL histórico original.
No fusionar la rama de reconciliación completa con main.
Funcionalidades observadas durante esa reconciliación
listar_personajes_disponibles
gestionar_mis_personajes
archivar_personaje_dm
crear_pnj_dm
listar_personajes_dm_gestion
listar_personajes_dm_visibilidad
cambiar_visibilidad_personaje_dm
renombrar_personaje_no_asignado_dm
Funciones de vivienda, pagos, obligaciones, mora y eventos.
Punto pendiente específico que aparecía en el informe
Verificar que listar_personajes_disponibles excluya personajes con visible_para_jugadores = false y que el cambio de visibilidad no interfiera con PNJ, archivados o asignados. No asumir que esto sigue pendiente si una sesión posterior lo cerró; consultar el checkpoint más reciente antes de actuar.
8. Incidente SQL del 13 de diciembre: no repetir
Se intentó aplicar una modificación a gestionar_objetos_manuales para controlar saldo insuficiente en compras manuales y ajustes.

El SQL falló con:

Código 42601.
Error de sintaxis cerca de \.
La causa visible fue pegar secuencias literales \n dentro del bloque PL/pgSQL en vez de saltos de línea reales.
El error muestra que el bloque de migración no se ejecutó correctamente. No registrar ese intento como migración aplicada. Antes de tocar esa función otra vez:

consultar la definición viva actual;
comprobar si el cambio de saldo insuficiente se incorporó por otra vía;
inspeccionar el historial de migraciones;
si sigue pendiente, preparar SQL limpio sin escapes literales;
aplicar una migración nueva solo después de verificar que no se haya aplicado ya.
9. Pendientes actuales priorizados
P1 — Experiencia del jugador
Revisar en modo lectura Citizen y Tienda publicados, sin modificar.
Resolver la atribución visible de obligaciones/gastos al personaje propietario.
Resolver cancelación de gastos recurrentes opcionales con conservación de deuda e historial.
Verificar la bandeja global de gastos variables del Arquitecto y su ciclo de resolución.
Mejorar claridad de navegación, estados y personaje activo solo donde haya fricción demostrable.
P2 — Cierre documental y de seguridad
Registrar exactamente qué permisos/RPC se revisaron y cuáles faltan.
Confirmar el estado de protección contra contraseñas filtradas, sin cambiarlo sin autorización.
Decidir qué advertencias de índices/initplan/políticas requieren acción y cuáles se aceptan documentadamente.
Resolver publicación controlada de los cambios de seguridad/reconciliación sin fusionar ramas completas por accidente.
Mantener un registro de las migraciones aplicadas y sus archivos en GitHub.
P3 — Integración/documentación
Revisar README y documentación técnica cuando el trabajo funcional pendiente esté cerrado.
Mantener snapshots claramente diferenciados de migraciones históricas.
Mantener el documento de control actualizado en cada checkpoint.
No prioritario / no reabrir
Repetir auditoría económica integral sin motivo.
Repetir conciliación del catálogo.
Repetir construcción de identidad/ficha ya aceptada.
Repetir las fases 2 y 3 previamente aceptadas.
Volver a probar en bloque todos los flujos de personajes sin un cambio que lo justifique.
10. Siguiente paso acordado
El siguiente frente debe ser E: experiencia del jugador, no repetir A/B ni volver a iniciar F desde cero.

La primera acción es una inspección de solo lectura de las versiones publicadas de citizen.html y tienda.html, y su relación con las funciones RPC actuales. El objetivo es elaborar un mapa breve de:

qué ve el jugador;
qué acciones puede completar;
qué mensajes/estados recibe;
qué datos se asocian a su personaje;
qué acciones requieren al Arquitecto;
qué pendientes UX/funcionales concretos persisten.
Después se elige un solo pendiente, se cambia una sola función/bloque y se verifica.

11. Registro de cambios al documento
Versión	Fecha	Cambio
1.0	15 dic 2026	Consolidación de avances, auditorías, decisiones, incidentes y prioridades recuperadas de las sesiones del 9–15 dic 2026
Este documento es la referencia operativa. Si una conversación futura contradice este registro, primero se debe localizar el checkpoint más reciente y resolver la diferencia antes de pedir al usuario que repita trabajo.
