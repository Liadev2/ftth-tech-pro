# FTTH Tech Pro - Versión Final

## Descripción
App móvil para técnicos FTTH con LLM genérico (Groq/OpenAI/Ollama) + backend Supabase.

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