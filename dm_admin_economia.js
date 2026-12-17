/* NIGHT XITY // MÓDULO ADMINISTRATIVO DE ECONOMÍA
 * Primera extracción independiente desde Citizen.
 * Alcance: obligaciones globales, solicitudes de pago y pago directo.
 * Requiere que dm_movimientos.html cargue Supabase JS v2 y este archivo.
 * No depende de personajeActivo, ficha ni del DOM de Citizen.
 */
(() => {
  "use strict";

  const formatoCorpos = monto =>
    `${Number(monto || 0).toLocaleString("es-MX", {
      minimumFractionDigits: 2,
      maximumFractionDigits: 2
    })} CORPOS`;

  const formatoFecha = fecha => fecha
    ? new Date(fecha).toLocaleString("es-MX", {
        timeZone: "America/Cancun",
        dateStyle: "medium",
        timeStyle: "short"
      })
    : "SIN FECHA";

  const escapar = valor => String(valor ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");

  const nombresConocidos = {
    "CV-017": "Desactivar publicidad",
    "CV-019": "Renta de vehículo",
    "CV-020": "Energía / combustible del vehículo",
    "CV-026": "Concepto de obligación"
  };

  async function iniciar() {
    const root = document.getElementById("dm-economia-module");
    if (!root) return;

    if (!window.nxSupabase) {
      if (!window.supabase?.createClient) {
        root.textContent = "NO SE PUDO CARGAR LA BIBLIOTECA DE SUPABASE.";
        return;
      }
      window.nxSupabase = window.supabase.createClient(
        "https://mxolzgerwrzeqcfmsxaa.supabase.co",
        "sb_publishable_ym1P2o0CCXd9E7H89nTaNA_CCldoI6a"
      );
    }

    root.innerHTML = `
      <section class="dm-module-section">
        <h2>ECONOMÍA // OBLIGACIONES</h2>
        <p class="item-info">Administración global de deudas, solicitudes y pagos. No incluye salarios ni pagos por trabajo.</p>
        <div id="dm-economia-status" class="item-info" role="status" aria-live="polite">VERIFICANDO ACCESO...</div>
        <div id="dm-economia-requests">
          <h3>SOLICITUDES DE PAGO PENDIENTES</h3>
          <div id="dm-economia-requests-list" class="item-info">CARGANDO...</div>
        </div>
        <div id="dm-economia-direct">
          <h3>REGISTRAR PAGO DIRECTO A UNA OBLIGACIÓN</h3>
          <label for="dm-economia-obligation">PERSONAJE Y OBLIGACIÓN</label>
          <select id="dm-economia-obligation">
            <option value="">ELIGE UNA OBLIGACIÓN</option>
          </select>
          <label for="dm-economia-amount">IMPORTE EN CORPOS</label>
          <input id="dm-economia-amount" type="number" min="0.01" step="0.01" placeholder="IMPORTE A REGISTRAR">
          <button id="dm-economia-pay" type="button">REGISTRAR PAGO A LA OBLIGACIÓN</button>
        </div>
      </section>`;

    const $ = id => document.getElementById(id);
    const status = $("dm-economia-status");
    const requests = $("dm-economia-requests-list");
    const selector = $("dm-economia-obligation");
    const amount = $("dm-economia-amount");
    const payButton = $("dm-economia-pay");

    try {
      const { data: { user }, error: authError } = await window.nxSupabase.auth.getUser();
      if (authError || !user) throw new Error("Inicia sesión para continuar.");

      const { data: perfil, error: perfilError } = await window.nxSupabase
        .from("perfiles").select("rol").eq("id", user.id).maybeSingle();

      if (perfilError || !perfil || perfil.rol !== "dm") {
        throw new Error("Acceso exclusivo para el Arquitecto.");
      }

      const [personajesResult, catalogoResult, obligacionesResult] = await Promise.all([
        window.nxSupabase.from("personajes")
          .select("id,nombre_clave,nombre_jugador,es_pnj")
          .is("archivado_en", null)
          .order("nombre_clave", { ascending: true }),
        window.nxSupabase.from("catalogo_gastos_vida")
          .select("id,descripcion,nombre"),
        window.nxSupabase.from("obligaciones_gastos_vida")
          .select("id,personaje_id,gasto_id,monto_base,multa_mora,cargo_reconexion,nueva_cuota,estado,vence_en")
          .in("estado", ["pendiente", "mora"])
          .order("vence_en", { ascending: true })
      ]);

      if (personajesResult.error) throw personajesResult.error;
      if (catalogoResult.error) throw catalogoResult.error;
      if (obligacionesResult.error) throw obligacionesResult.error;

      const personajes = personajesResult.data || [];
      const personajesMap = new Map(personajes.map(p => [p.id, p]));
      const nombres = new Map((catalogoResult.data || []).map(item => [
        String(item.id), item.descripcion || item.nombre || String(item.id)
      ]));
      const nombreConcepto = id => nombres.get(String(id)) ||
        nombresConocidos[String(id)] || String(id || "OBLIGACIÓN");

      const obligaciones = obligacionesResult.data || [];
      const ids = obligaciones.map(o => o.id);
      const [cargosResult, pagosResult] = ids.length
        ? await Promise.all([
            window.nxSupabase.from("cargos_reactivacion")
              .select("id,obligacion_id,monto,multa_mora,estado")
              .in("obligacion_id", ids),
            window.nxSupabase.from("pagos_obligaciones")
              .select("id,obligacion_id,monto,estado,solicitado_por,solicitado_en,pagado_en,saldo_despues,motivo_rechazo")
              .in("obligacion_id", ids)
              .order("solicitado_en", { ascending: true })
          ])
        : [{ data: [], error: null }, { data: [], error: null }];

      if (cargosResult.error) throw cargosResult.error;
      if (pagosResult.error) throw pagosResult.error;

      const cargosMap = new Map();
      (cargosResult.data || []).filter(c => c.estado !== "liquidada").forEach(c => {
        const list = cargosMap.get(c.obligacion_id) || [];
        list.push(c);
        cargosMap.set(c.obligacion_id, list);
      });

      const pagosMap = new Map();
      (pagosResult.data || []).forEach(p => {
        const list = pagosMap.get(p.obligacion_id) || [];
        list.push(p);
        pagosMap.set(p.obligacion_id, list);
      });

      const saldo = obligacion => {
        const base = Number(obligacion.monto_base || 0) +
          Number(obligacion.multa_mora || 0) +
          Number(obligacion.cargo_reconexion || 0) +
          Number(obligacion.nueva_cuota || 0);
        const extras = (cargosMap.get(obligacion.id) || [])
          .reduce((sum, c) => sum + Number(c.monto || 0) + Number(c.multa_mora || 0), 0);
        const pagado = (pagosMap.get(obligacion.id) || [])
          .filter(p => p.estado === "aprobado")
          .reduce((sum, p) => sum + Number(p.monto || 0), 0);
        return Math.max(0, Math.round((base + extras - pagado + Number.EPSILON) * 100) / 100);
      };

      const pendientes = obligaciones.filter(o => saldo(o) > 0);
      pendientes.forEach(o => {
        const personaje = personajesMap.get(o.personaje_id);
        const identidad = personaje
          ? `${personaje.nombre_jugador || personaje.nombre_clave} // ${personaje.nombre_clave}`
          : "PERSONAJE NO ENCONTRADO";
        selector.add(new Option(
          `${identidad} — ${nombreConcepto(o.gasto_id)} — saldo ${formatoCorpos(saldo(o))}`,
          o.id
        ));
      });

      const solicitudes = (pagosResult.data || []).filter(p => p.estado === "solicitado");
      if (!solicitudes.length) {
        requests.textContent = "NO HAY SOLICITUDES DE PAGO PENDIENTES.";
      } else {
        const solicitantes = [...new Set(solicitudes.map(p => p.solicitado_por).filter(Boolean))];
        const [asignacionesResult, perfilesResult] = solicitantes.length
          ? await Promise.all([
              window.nxSupabase.from("asignaciones")
                .select("perfil_id,personaje_id")
                .in("perfil_id", solicitantes),
              window.nxSupabase.from("perfiles")
                .select("id,rol")
                .in("id", solicitantes)
            ])
          : [{ data: [], error: null }, { data: [], error: null }];

        const personajeSolicitante = new Map((asignacionesResult.data || []).map(a =>
          [`${a.perfil_id}:${a.personaje_id}`, a.personaje_id]
        ));
        const rolSolicitante = new Map((perfilesResult.data || []).map(p => [p.id, p.rol]));

        requests.innerHTML = solicitudes.map(pago => {
          const obligacion = obligaciones.find(o => o.id === pago.obligacion_id);
          const afectado = obligacion ? personajesMap.get(obligacion.personaje_id) : null;
          const solicitanteId = personajeSolicitante.get(`${pago.solicitado_por}:${obligacion?.personaje_id}`);
          const solicitante = solicitanteId ? personajesMap.get(solicitanteId) : null;
          const nombreSolicitante = solicitante?.nombre_jugador ||
            (rolSolicitante.get(pago.solicitado_por) === "dm" ? "ARQUITECTO" : "CUENTA SIN IDENTIFICAR");
          const claveSolicitante = solicitante?.nombre_clave || "SOLICITUD";
          return `<article class="dm-economia-request">
            <strong>${escapar(nombreSolicitante)} // ${escapar(claveSolicitante)}</strong>
            <p class="item-info">
              PERSONAJE: ${escapar(afectado?.nombre_clave || "NO ENCONTRADO")}<br>
              OBLIGACIÓN: ${escapar(nombreConcepto(obligacion?.gasto_id))}<br>
              IMPORTE SOLICITADO: ${formatoCorpos(pago.monto)}<br>
              SALDO ACTUAL: ${formatoCorpos(obligacion ? saldo(obligacion) : 0)}<br>
              FECHA: ${formatoFecha(pago.solicitado_en)}
            </p>
            <button type="button" data-pago-id="${pago.id}" data-aprobar="true">APROBAR Y COBRAR</button>
            <button type="button" data-pago-id="${pago.id}" data-aprobar="false">RECHAZAR</button>
          </article>`;
        }).join("");

        requests.addEventListener("click", async event => {
          const button = event.target.closest("[data-pago-id]");
          if (!button) return;
          button.disabled = true;
          const { error } = await window.nxSupabase.rpc("resolver_pago_obligacion", {
            p_pago_id: button.dataset.pagoId,
            p_aprobar: button.dataset.aprobar === "true",
            p_motivo_rechazo: button.dataset.aprobar === "true" ? null : "RECHAZADO POR DM"
          });
          if (error) {
            status.textContent = "NO SE PUDO RESOLVER LA SOLICITUD: " + error.message;
            button.disabled = false;
            return;
          }
          location.reload();
        });
      }

      payButton.addEventListener("click", async () => {
        const id = selector.value;
        const monto = Number(amount.value);
        const obligacion = pendientes.find(o => o.id === id);
        const maximo = obligacion ? saldo(obligacion) : 0;
        if (!id || !Number.isFinite(monto) || monto <= 0 || monto > maximo) {
          status.textContent = `IMPORTE INVÁLIDO. EL MÁXIMO ES ${formatoCorpos(maximo)}.`;
          return;
        }
        payButton.disabled = true;
        const { error } = await window.nxSupabase.rpc("registrar_pago_dm_obligacion", {
          p_obligacion_id: id,
          p_monto: Math.round(monto * 100) / 100,
          p_clave_idempotencia: crypto.randomUUID()
        });
        if (error) {
          status.textContent = "NO SE PUDO REGISTRAR EL PAGO: " + error.message;
          payButton.disabled = false;
          return;
        }
        status.textContent = "PAGO REGISTRADO CORRECTAMENTE.";
        location.reload();
      });

      status.textContent = `MÓDULO INDEPENDIENTE CARGADO. ${pendientes.length} OBLIGACIONES CON SALDO.`;
    } catch (error) {
      status.textContent = "NO SE PUDO INICIAR ECONOMÍA: " + (error?.message || error);
      console.error("DM ECONOMÍA:", error);
    }
  }

  window.NightXityDmEconomia = { iniciar };
  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", iniciar, { once: true });
  } else {
    iniciar();
  }
})();
