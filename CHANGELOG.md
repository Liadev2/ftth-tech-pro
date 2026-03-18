# Changelog

## [1.0.0] - 2026-03-18

### Added
- **Vídeo IA**: Barrido 15-20 s con grabación real o captura de fotos. OCR on-device (Google ML Kit) extrae ID cliente, serial ONU, señal dBm. Precisión mínima 75%, fallback manual con "Reintentar".
- **Firma WhatsApp/Email**: Link dinámico HMAC con TTL 24h. Envío por WhatsApp o email para firma del cliente.
- **Formularios dinámicos**: Campos según tipo de incidencia (instalación, reconexión, corte, mantenimiento, queja). Persistencia offline con formDataJson.
- **GPS auto-status**: Detección automática En camino → En casa cliente → Inicio trabajo. Geofencing 100 m por dirección del ticket. Sin clicks manuales.
- **Material inteligente**: API agente-ia-isp para lista de material según tipo de ticket. Checklist editable.
- **Sync Supabase**: Tickets + formDataJson + video_captures + firmaLink. Offline-first, sync cuando hay red.
- **Tests**: video_ocr_test, gps_status_test, agente_material_test.

### Technical
- Flutter 3.x, Hive, Supabase, geolocator, geocoding, camera, video_thumbnail
- Edge Function `material-inteligente` para material IA
