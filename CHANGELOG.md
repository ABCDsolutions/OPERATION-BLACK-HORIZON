# Changelog

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/). Versionado `0.<hito>.<parche>`.

## [0.2.0-m2] — 2026-12-02
### Añadido
- **Armas**: AR-K7 Kestrel (fusil de asalto), CX-11 Lince (carabina, ráfaga de 3) y DMR-30 Halcón (tirador designado
  con mira ×3), definidas en `resources/weapons/*.tres`. Calibres ficticios K5 y K7.
- **Balística** por segmentos: caída, arrastre, pérdida de daño con la distancia, penetración de madera/chapa.
- **Disparo**: modos semi/ráfaga/auto, dispersión por postura/movimiento/bloom, retroceso con recuperación parcial,
  apuntado con zoom y sensibilidad reducida, balanceo del cañón por respiración y heridas, sin disparar corriendo.
- **Recarga** con cargadores individuales (táctica 30+1 que guarda el parcial, en vacío más lenta), comprobar cargador.
- **Salud**: zonas (cabeza/torso/brazos/piernas), sangrado, vendaje, cojera, brazo herido, daño por caída, muerte.
- **Interacción** (F): puertas con bisagra, cajas de munición, armeros. **Inventario** con peso que afecta al movimiento.
- **Arma en primera persona** procedural con fogonazo, animación de recarga y retracción ante paredes; mira telescópica.
- **Audio** espacial con sonidos sintetizados propios (disparos, mecánica, pasos, impactos, puerta, vendaje).
- **HUD**: arma/modo/cargadores, mensajes, indicación de interacción, estado de heridas, viñeta de daño, pantalla de muerte.
- **Mapa**: galería de tiro 25–200 m, muros de penetración, armería junto al spawn, puertas en el edificio, 18 dianas.
- ADR-0010 (combate). 47 pruebas nuevas (95 en total).

### Corregido
- El runner de pruebas detectaba recursos retenidos al salir: los reproductores de audio se detienen al salir del árbol.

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
