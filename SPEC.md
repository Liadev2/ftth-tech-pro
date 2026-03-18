# SPEC v1.0 — App Técnicos FTTH Offline con Vídeo IA

> Versión: **1.0.0** · Última actualización: 2026-03-18
> Modo: Spec-Driven Development estricto — ningún código se escribe sin aprobación humana.

---

## 1. Problema Real

Basado en 10 años como técnico FTTH, las operaciones en campo enfrentan:

- **Sin conectividad fiable**: zonas rurales y exteriores sin cobertura; apps que requieren red fallan o pierden datos.
- **Entrada manual lenta**: transcribir ID cliente, serial ONU y niveles de señal desde etiquetas/equipos consume 3-5 min por ticket.
- **Formularios genéricos**: todos los tickets piden los mismos campos; instalación vs reconexión vs corte tienen necesidades distintas.
- **Status manual**: el técnico debe marcar "en ruta", "en sitio", "completado" a mano; se olvida o tarda.
- **Material sin soporte**: listar lo usado es manual; no hay sugerencias ni integración con inventario.
- **Firma cliente**: papel, fotos, o WhatsApp manual; sin trazabilidad ni link verificable.
- **Desconexión con backend**: tickets creados en campo no fluyen al agente IA ni al sistema de soporte centralizado.

---

## 2. Objetivos

- **Offline-first**: la app debe funcionar sin red; sync automático cuando haya conexión.
- **Reducir 20-35% el tiempo por ticket**: vídeo barrido + OCR on-device, formularios dinámicos y auto-status por GPS.
- **Trazabilidad completa**: firma digital con link dinámico, materiales reportados a API, integración con agente-ia-isp.

---

## 3. Features Detalladas

### 3.1 Offline con Hive/Isar + Sync Supabase

- Persistencia local con **Hive** o **Isar** (DB NoSQL embebida en Flutter).
- Modelos: `Ticket`, `Cliente`, `Material`, `Firma`, etc.
- Sync bidireccional con **Supabase** cuando haya conectividad.
- Cola de operaciones pendientes (crear/actualizar) que se envían al conectar.
- Detección de estado de red; indicador visual en UI.

### 3.2 Vídeo Barrido + TFLite OCR on-device

- **Camera package** (Flutter): grabar vídeo corto de barrido sobre etiquetas/equipos (ID cliente, serial ONU, señal).
- **TFLite** ejecutado on-device: modelo OCR entrenado para extraer:
  - ID del cliente
  - Serial de la ONU
  - Nivel de señal (dBm)
- Resultados mostrados en UI para confirmación/edición antes de guardar.
- Sin envío de vídeo a la nube; procesamiento 100% local.

### 3.3 Formularios Dinámicos

- Campos dependientes del **tipo de ticket**: instalación, reconexión, corte, mantenimiento, queja.
- Solo se muestran los campos necesarios para cada tipo.
- Esquemas definidos en configuración (JSON o código); fácil extensión.
- Validación antes de enviar; soporte offline.

### 3.4 GPS Auto-status

- **Geolocator**: obtener ubicación en segundo plano cuando la app está activa.
- **Geofencing** (o lógica de proximidad): al acercarse a la dirección del cliente → status automático "en sitio"; al alejarse tras completar → "completado".
- Opción manual de override: técnico puede forzar status si el geofencing no aplica.

### 3.5 Lista Inteligente de Material

- UI para registrar materiales usados en el ticket.
- Llamada a **API del Agente IA** (agente-ia-isp): sugerencias de material según tipo de ticket, historial o contexto.
- Respuesta mostrada al técnico; selección y cantidad editable.
- Sync de materiales usados hacia Supabase/inventario.

### 3.6 Firma Cliente vía WhatsApp/email

- Generación de **link dinámico** (firmado, con TTL) que el cliente abre en navegador.
- El cliente firma en pantalla táctil; captura almacenada.
- Envío del link por **WhatsApp** o **email**; trazabilidad de apertura y firma.

### 3.7 Integración API con Agente IA ISP (LangGraph Tickets)

- Los tickets creados/actualizados en la app se envían al backend **agente-ia-isp**.
- API REST o Supabase Edge Functions: el agente procesa con **LangGraph** (clasificación, resolución, escalamiento).
- Flujo bidireccional: el técnico puede recibir diagnósticos/sugerencias del agente para el ticket actual.

---

## 4. Stack Tecnológico

| Capa              | Tecnología                     | Justificación                                           |
| ----------------- | ------------------------------ | ------------------------------------------------------- |
| Framework         | Flutter 3.x                    | Multiplataforma, soporte offline, acceso cámara/GPS     |
| Persistencia local| Hive / Isar                    | NoSQL embebida, sync-friendly, rápido en móvil         |
| Backend sync      | Supabase                       | PostgreSQL, Realtime, Auth, Edge Functions              |
| OCR on-device     | TFLite                         | Modelo OCR ligero; inferencia local sin red             |
| Cámara            | camera / image_picker          | Captura de vídeo barrido para extracción de datos       |
| Geolocalización   | geolocator + geofencing        | Posición en tiempo real, detección de proximidad        |
| LLM / IA remota   | Groq / OpenAI (genérico)       | Diagnóstico, sugerencias de material; configurable     |
| Agente backend    | agente-ia-isp (LangGraph)      | Orquestación de tickets, clasificación, resolución      |
| Firma cliente     | Link dinámico + storage        | Verificación, TTL, trazabilidad                         |
| Cifrado           | AES-256-GCM (Flutter crypto)   | Datos sensibles en reposo (local y Supabase)            |

---

## 5. Roadmap MVP (Semanas 1-8)

| Semana | Alcance                                                                 |
| ------ | ----------------------------------------------------------------------- |
| 1-2    | Scaffold Flutter + Hive/Isar + Supabase; modelos base; sync básico      |
| 3      | Formularios dinámicos por tipo de ticket; persistencia offline          |
| 4      | Integración cámara + TFLite OCR (ID, serial, señal); UI de confirmación  |
| 5      | GPS auto-status (geolocator + geofencing simplificado)                   |
| 6      | Lista inteligente de material; API al Agente IA                          |
| 7      | Firma cliente: link dinámico + envío WhatsApp/email                      |
| 8      | Integración completa con agente-ia-isp; pruebas E2E; polish              |

Cada semana termina con entrega funcional y aprobación antes de continuar.

---

## 6. Seguridad y Cifrado

| Aspecto              | Medida                                                                 |
| -------------------- | ---------------------------------------------------------------------- |
| **Datos en reposo**   | AES-256-GCM para PII (documento, teléfono, dirección sensible)        |
| **Sync**             | HTTPS obligatorio; tokens Supabase con refresh                          |
| **Link de firma**    | Firma HMAC, TTL corto (ej. 24h); no reutilizable                        |
| **TFLite**           | Modelo local; ningún frame de vídeo sale del dispositivo                |
| **API Agente IA**    | Autenticación por API Key o JWT; rate limiting                          |
| **Credenciales**     | Variables de entorno; nunca en código ni repositorio                    |

---

## 7. Orden de Implementación

```text
Semana 1-2: Scaffold + Sync     ──▶ Aprobación ──▶
Semana 3: Formularios dinámicos  ──▶ Aprobación ──▶
Semana 4: Vídeo + TFLite OCR    ──▶ Aprobación ──▶
Semana 5: GPS auto-status       ──▶ Aprobación ──▶
Semana 6: Material inteligente  ──▶ Aprobación ──▶
Semana 7: Firma cliente        ──▶ Aprobación ──▶
Semana 8: Integración Agente IA ──▶ v1.0 Release
```

Cada feature sigue el ciclo:

1. **Plan**: diff propuesto con archivos y cambios.
2. **Aprobación**: usuario dice "OK, proceed".
3. **Implementación**: máximo 1 archivo a la vez.
4. **Test**: subagent tester ejecuta tests.
5. **Siguiente feature**.
