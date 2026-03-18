// Supabase Edge Function: tickets-assign
// SPEC 3.7: Recibir tickets del Agente. Auto-asignación por cercanía GPS.
// Conectar a agente-ia-isp para lógica real.

import "jsr:@supabase/functions-js/edge_runtime.d.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

// Mock para desarrollo. Sustituir por query a DB/agente-ia-isp por cercanía.
const MOCK_TICKETS = [
  {
    id: "TKT-assign-1",
    tipo: "Instalación",
    direccion: "Calle Ejemplo 1",
    cliente: "Cliente asignado",
    descripcion: "Nueva instalación FTTH",
    materialRecomendado: ["Patchcord SC/APC", "Conector", "Latiguillo SC/APC"],
    estado: "Pendiente",
  },
];

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const url = new URL(req.url);
    const lat = url.searchParams.get("lat");
    const lng = url.searchParams.get("lng");
    // TODO: filtrar/ordenar por distancia usando lat/lng y geocoding
    const tickets = MOCK_TICKETS;

    return new Response(
      JSON.stringify({ tickets }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 200 }
    );
  } catch {
    return new Response(
      JSON.stringify({ tickets: [] }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 200 }
    );
  }
});
