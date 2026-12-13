-- Night Xity — Cierra la escritura directa de los clientes a las tablas base.
--
-- VULNERABILIDAD (crítica, confirmada en producción):
-- Con la llave publishable, un jugador autenticado podía, desde la consola del
-- navegador, hacer UPDATE/INSERT/DELETE directo sobre public.personajes usando
-- la API REST (PostgREST), saltándose por completo las funciones RPC que validan
-- saldo, propiedad del personaje y rol de DM.
-- El saldo del personaje se calcula sobre personajes.ficha.economia.movimientos,
-- así que un movimiento de 'ingreso' inyectado a mano se vuelve saldo REAL y
-- gastable (se demostró inyectar miles de CORPOS). El mismo hueco permite meter
-- armas o implantes inexistentes, y -- si el rol es escribible -- escalar a DM
-- editando public.perfiles, o autoasignarse fichas en public.asignaciones.
--
-- CAUSA RAÍZ:
-- El rol `authenticated` (y/o `anon`) tiene privilegio de escritura directa sobre
-- estas tablas. En el diseño correcto, el cliente SOLO debe leerlas; toda
-- escritura ocurre a través de funciones SECURITY DEFINER que validan.
--
-- ARREGLO:
-- Revocar INSERT/UPDATE/DELETE/TRUNCATE a `anon` y `authenticated` sobre las
-- tablas base. Las funciones RPC NO se ven afectadas: corren como propietario
-- (SECURITY DEFINER) y conservan sus privilegios. Se conserva SELECT, y RLS
-- sigue gobernando qué filas ve cada quién.
--
-- NO se toca public.ficha_datos_manuales: el jugador edita ahí su hoja por
-- diseño, con CHECKs y RLS propios (migración 20261122171351).

REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON TABLE
    public.personajes,
    public.perfiles,
    public.asignaciones,
    public.catalogo_productos,
    public.catalogo_gastos_vida,
    public.suscripciones_gastos_vida,
    public.solicitudes_gastos_vida
FROM anon, authenticated;

-- Comprobación: después de aplicar esto, un UPDATE directo a public.personajes
-- hecho como `authenticated` desde el cliente debe ser rechazado (permiso
-- denegado / 0 filas), mientras que realizar_compra_multiple, crear_personaje_jugador,
-- pagar_ingreso_dm y demás RPC siguen funcionando igual.
