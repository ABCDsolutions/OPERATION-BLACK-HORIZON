# Changelog

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/). Versionado `0.<hito>.<parche>`.

## [0.1.0-m1] — 2026-12-02
### Añadido
- **M0**: proyecto Godot 4.5.1 (Forward+, Jolt, 1080p), estructura de carpetas, CLAUDE.md, AGENTS.md, 10 definiciones de
  subagentes (`.claude/agents/`), documentos de diseño (juego, arquitectura, IA, misiones, arte), roadmap, tareas, plan de
  pruebas, licencias, ADR 0001–0009, CI en GitHub Actions.
- **M1 — Jugador**: controlador FPS con aceleración/inercia, trote/paso lento/carrera, posturas de pie/agachado/tumbado con
  comprobación de espacio y transición suave, salto con coste de estamina, inclinación Q/E limitada por paredes,
  límites de pitch por postura, balanceo de cámara, respiración por fatiga, FOV en carrera, golpe de aterrizaje,
  señales `footstep`/`landed`/`jumped`/`stance_changed`.
- **M1 — Estamina**: gasto por carrera y salto, agotamiento con umbral de recuperación, recuperación por postura,
  penalización por carga.
- **M1 — UI**: HUD minimal (brújula en cinta, estamina, postura, diagnóstico F3), menú principal, menú de pausa,
  panel de configuración (calidad, escala de render FSR, FOV, sensibilidad, invertir Y, pantalla completa, vsync, balanceo)
  con persistencia en `user://settings.cfg`.
- **M1 — Mundo**: campo de pruebas generado (pista de 100 m, rampas 15/30/45/60°, escalera, túneles de 1.4 m y 0.75 m,
  coberturas bajas/altas con dianas, edificio de dos plantas con escalera interior, contenedores, campo de 160 objetos),
  material greybox con cuadrícula métrica, cielo procedural y presets de entorno.
- **M1 — Herramientas**: benchmark (`--benchmark`, `tools/benchmark.sh`), capturas (`--screenshot`, `--view`),
  runner de pruebas headless con 48 pruebas.
