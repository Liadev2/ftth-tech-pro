// Supabase Edge Function: material-inteligente
// SPEC 3.5: Sugerencias de material según tipo de ticket.
// Conecta aquí tu agente-ia-isp (LangGraph) para lógica avanzada.

import "jsr:@supabase/functions-js/edge_runtime.d.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

// Mapa simple por tipo de ticket (reemplazar por llamada a agente-ia-isp)
const MATERIAL_POR_TIPO: Record<string, string[]> = {
  instalación: ["Latiguillo SC/APC", "Splitter 1:2", "Caja derivación", "Clips fibra"],
  instalacion: ["Latiguillo SC/APC", "Splitter 1:2", "Caja derivación", "Clips fibra"],
  reconexión: ["Latiguillo SC/APC"],
  reconexion: ["Latiguillo SC/APC"],
  corte: ["Latiguillo SC/APC", "Empalme mecánico"],
  avería: ["Latiguillo SC/APC", "ONT de repuesto"],
  averia: ["Latiguillo SC/APC", "ONT de repuesto"],
  mantenimiento: ["Latiguillo SC/APC", "Limpieza óptica"],
  default: ["Latiguillo SC/APC"],
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const { tipo = "", direccion = "", descripcion = "" } = await req.json();
    const tipoNorm = (tipo as string).toLowerCase().replace(/í/g, "i").replace(/á/g, "a").replace(/\s/g, "");

    let materiales = MATERIAL_POR_TIPO[tipoNorm];
    if (!materiales) {
      // Match parcial: "averiafibra" -> averia, "instalacionnueva" -> instalacion
      for (const [k, v] of Object.entries(MATERIAL_POR_TIPO)) {
        if (k !== "default" && tipoNorm.includes(k)) {
          materiales = v;
          break;
        }
      }
    }
    materiales ??= MATERIAL_POR_TIPO.default;

    return new Response(
      JSON.stringify({ materiales }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 200 }
    );
  } catch {
    return new Response(
      JSON.stringify({ materiales: ["Latiguillo SC/APC"] }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 200 }
    );
  }
});
