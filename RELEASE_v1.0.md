# Release v1.0.0 — FTTH Tech Pro

## Preparación

```bash
# 1. Verificar tests
flutter test

# 2. Actualizar versión (ya en pubspec.yaml: 1.0.0+1)

# 3. Crear tag
git add .
git commit -m "Release v1.0.0"
git tag -a v1.0.0 -m "FTTH Tech Pro v1.0 - Vídeo IA, Firma WhatsApp, GPS auto-status"

# 4. Push
git push origin main
git push origin v1.0.0
```

## Crear Release en GitHub

1. Ir a **Releases** → **Create a new release**
2. Tag: `v1.0.0`
3. Title: `FTTH Tech Pro v1.0`
4. Descripción: copiar de `CHANGELOG.md` sección 1.0.0

## Assets opcionales
- `ftth_tecnico_app.apk` (build Android)
- Screenshots de `docs/screenshots/`
