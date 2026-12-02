# Estado del proyecto

> Documento para retomar el desarrollo **sin historial de conversación**. Actualizar al cerrar cada sesión de trabajo.

- **Última actualización**: 2026-12-02
- **Versión**: 0.1.0-m1
- **Hito actual**: M1 completo en código y pruebas automáticas · **siguiente: M2 (armas, interacción, salud)**
- **Motor**: Godot 4.5.1-stable (estándar). Renderer Forward+ (provisional, ADR-0002). Física Jolt.
- **Repositorio**: el repo es el proyecto Godot (sin subcarpeta `BlackHorizon/`).

## Qué funciona hoy (verificado)
| Funcionalidad | Verificación |
|---|---|
| Arranque, menú principal → campo de pruebas | Ejecutado con Xvfb + render por software (lavapipe/llvmpipe); sin errores de script |
| Movimiento con inercia, carrera, paso lento, posturas, salto, inclinación | 12 pruebas de integración física + unitarias |
| Estamina/agotamiento/carga | 7 pruebas unitarias + integración (carrera gasta) |
| Rampas ≤45° subibles, 60° no; escalera; planta superior del edificio | Pruebas de integración sobre el mapa real |
| HUD (brújula, estamina, postura) | Capturas de pantalla revisadas visualmente (render por software) |
| Presets gráficos y persistencia de ajustes | Pruebas unitarias (viewport y archivo); panel de ajustes **no** probado con ratón real |
| Benchmark | Ejecutado en Forward+, Mobile y Compatibility con lavapipe → el *pipeline* funciona; las cifras no valen (sin GPU) |
| Suite completa | `tools/run_tests.sh` → **48 passed, 0 failed**, log sin `SCRIPT ERROR` |

## Qué NO está verificado (pendiente en la máquina objetivo)
1. Rendimiento real en GTX 1650 → `tools/benchmark.sh` (decide ADR-0002).
2. Sensaciones de control con ratón/teclado reales (inercia, sensibilidad, balanceo) → TEST_PLAN.md §3.
3. Menús con ratón real, pantalla completa, vsync, F11.
4. Audio: no hay ningún sonido todavía.

## Cómo continuar (nueva sesión)
1. Leer `CLAUDE.md`, `AGENTS.md`, este archivo y `docs/TASKS.md` (sección "Siguiente: M2").
2. Instalar Godot 4.5.1 si no está (`godot --version`). En la nube sin GPU: también `xvfb-run` para capturas.
3. `godot --headless --path . --import` y `tools/run_tests.sh` → debe dar 48/48.
4. Empezar M2 por el ADR de combate y `WeaponData`.

## Puntos de extensión ya preparados
- `PlayerController.footstep(pos, loudness)` → percepción auditiva (M4).
- `PlayerController.landed(impact_speed)` → daño por caída (M2).
- `StaminaModel.breathing_intensity()` → balanceo del arma (M2) y audio de respiración.
- `MovementConfig.load_kg` → peso del inventario (M2).
- `Compass.bearing()` → marcadores de objetivos (M6).
- `PlayerIntent` → reutilizable por NPC (M3).
- Capas de colisión reservadas en ARCHITECTURE.md §4.

## Problemas conocidos
Ver "Deuda técnica conocida" en `docs/TASKS.md` (colisión tumbado simplificada, escaleras con rampa, física 60 Hz sin
interpolación, aviso esporádico de Jolt en headless, UI por código).

## Entorno en el que se construyó esta versión
Contenedor en la nube Ubuntu 24.04, 4 CPU, 16 GB, **sin GPU**. Godot 4.5.1 descargado de las releases oficiales de GitHub;
`mesa-vulkan-drivers` instalado en el contenedor para Vulkan por software. Nada se instaló en la máquina del usuario.
