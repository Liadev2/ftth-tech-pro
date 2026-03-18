# FTTH Tech Pro — v1.0

App móvil offline-first para técnicos FTTH con vídeo IA, firma WhatsApp y geofencing automático.

## Screenshots

| Vídeo barrido | Formulario dinámico | Firma WhatsApp |
|:---:|:---:|:---:|
| ![](docs/screenshots/video_barrido.png) | ![](docs/screenshots/formulario_dinamico.png) | ![](docs/screenshots/firma_whatsapp.png) |
| Grabación 15-20 s, OCR on-device | Campos por tipo incidencia | Link enviado al cliente |

> Placeholders: añadir PNG en `docs/screenshots/`. Ver `docs/screenshots/README.md`.

## Características 2026

| Feature | Descripción |
|---------|-------------|
| **Vídeo IA** | Barrido 15-20 s → OCR on-device extrae ID cliente, serial ONU, señal dBm. Grabación real o captura de fotos. Precisión mínima 75%, fallback manual. |
| **Firma WhatsApp** | Link dinámico (HMAC, TTL 24h) generado localmente. Envío por WhatsApp o email para que el cliente firme en navegador. |
| **Formularios dinámicos** | Campos según tipo de incidencia (instalación, reconexión, corte, mantenimiento, queja). Persistencia offline. |
| **GPS auto-status** | Sin clicks: En camino → En casa cliente → Inicio trabajo. Geofencing por dirección del ticket. Sync cuando hay red. |
| **Material inteligente** | API agente-ia-isp: lista mínima de material según tipo de ticket. Checklist editable offline. |

## Instalación móvil
```bash
flutter pub get
flutter run
```

## Configuración LLM (diagnóstico IA)
Variables de entorno (prioridad: Groq → OpenAI → Ollama local):
- `GROQ_API_KEY` — por defecto, Llama-3.1-70B (~<4s)
- `OPENAI_API_KEY` — fallback
- Ollama en localhost:11434 — fallback local sin clave

## Instalación panel web admin (opcional)
```bash
cd web_admin
flutter run -d edge
```

## Docker (backend Supabase)
```bash
docker-compose up -d
```

## Tests
```bash
flutter test test/video_ocr_test.dart test/gps_status_test.dart test/agente_material_test.dart
```

## Uso
- App móvil: offline-first, sync automático (tickets + formDataJson + vídeo + firma link)
- LLM: diagnóstico en <4s cuando hay red
- PDF automático al cerrar ticket

---

## Cómo probar en campo

1. **Preparación**
   - Configurar Supabase (URL + anon key) en `main.dart` o env
   - Opcional: `GROQ_API_KEY` o `OPENAI_API_KEY` para diagnóstico IA
   - Desplegar Edge Function `material-inteligente` si usas material IA

2. **Dispositivo físico recomendado**
   - Android o iOS con cámara y GPS
   - `flutter run` en dispositivo conectado por USB

3. **Flujo de prueba**
   - Crear ticket de prueba (ej. Avería fibra, Calle Sol 23)
   - Abrir ticket → estado pasa a "En camino" automáticamente
   - Moverte a ~100 m de la dirección del ticket → "En casa cliente"
   - Esperar 60 s → "Inicio trabajo"
   - Grabar barrido vídeo o usar fotos → revisar OCR
   - Enviar firma por WhatsApp (teléfono de prueba)
   - Cerrar ticket → PDF generado, sync a Supabase

4. **Modo offline**
   - Activar modo avión: la app sigue funcionando
   - Al reconectar: sync automático al próximo guardado/cierre

---

## Pack Agente IA + App Técnicos

| Componente | Repositorio / Recurso | Rol |
|------------|------------------------|-----|
| **App Técnicos** | Este repo (`ftth_tecnico_app`) | Flutter offline-first, vídeo OCR, GPS, firma |
| **Agente IA ISP** | `agente-ia-isp` (LangGraph) | Clasificación tickets, material inteligente, resolución |
| **Supabase** | Proyecto cloud | PostgreSQL, Auth, Edge Functions, Storage |
| **Edge Function** | `supabase/functions/material-inteligente` | API material según tipo de ticket |
| **Panel admin** | `web_admin/` | Consulta tickets, dashboard |

**Integración mínima:**
- App envía tickets a Supabase (`tickets`, `video_captures`)
- Agente IA consume desde Supabase o webhooks
- Material IA: app llama `AGENTE_IA_ISP_URL` o Supabase Function

---

## Release v1.0

Ver `CHANGELOG.md` y `RELEASE_v1.0.md` para preparar la release en GitHub.