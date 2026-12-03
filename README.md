# Operation Black Horizon

FPS táctico militar semirrealista para un jugador, completamente offline, hecho con **Godot 4.5 + GDScript**.
Región ficticia, escuadrón de NPC autónomos, misiones rejugables con semillas reproducibles.

> Estado: **M6 — Sistema de misiones** (build de desarrollo `0.6.0-m6`).
> Lo que existe hoy y lo que falta está en [PROJECT_STATE.md](PROJECT_STATE.md).

## Requisitos

- Godot **4.5.1** (estándar, no .NET): <https://godotengine.org/download/archive/4.5.1-stable/>
- Objetivo de referencia: Ubuntu 24.04, GTX 1650, 16 GB RAM, 1920×1080, 60 FPS.

## Ejecutar

```bash
godot --path .                      # menú principal
godot --path . -- --range           # directo al campo de pruebas
godot --path . -- --mission=ejercicio_cerrojo --seed=42   # misión directa (semilla opcional)
godot --path . -- --mission=operacion_valle_seco          # vertical slice "Valle Seco" (misión rápida)
# Menú principal → "Nueva campaña" / "Continuar campaña": base, equipo, escuadra y guardado (M8, M10)
godot -e --path .                   # abrir en el editor
```

### Controles

| Acción | Tecla |
|---|---|
| Moverse | W A S D |
| Correr (mantener) | Shift |
| Paso lento (alternar) | X |
| Saltar | Espacio (desde agachado/tumbado: levantarse) |
| Agacharse (alternar) | C o Ctrl |
| Cuerpo a tierra (alternar) | Z |
| Inclinarse | Q / E |
| Disparar / Apuntar | Clic izquierdo / clic derecho (mantener) |
| Recargar | R |
| Modo de fuego | B |
| Comprobar cargador | T |
| Vendarse | H |
| Linterna (te delata de noche) | L |
| Interactuar (puertas, armeros, munición) | F |
| Pausa | Esc |
| Diagnóstico (FPS, velocidad, estamina) | F3 |
| Órdenes al escuadrón (menú radial: mantener, apuntar con el ratón, soltar) | V |
| Depuración de IA (conducta y utilidades sobre cada NPC) | F4 |
| Pantalla completa | F11 |

## Pruebas

```bash
tools/run_tests.sh            # suite headless completa (unitarias + integración física)
tools/run_tests.sh stamina    # sólo archivos cuyo nombre contenga "stamina"
```

El script falla si hay pruebas fallidas **o** cualquier `SCRIPT ERROR`/`ERROR:` del motor en el log.
La CI de GitHub Actions ejecuta lo mismo en cada push y PR.

## Benchmark de renderizado

```bash
tools/benchmark.sh                                     # matriz renderer × preset (en la máquina objetivo)
tools/export_linux.sh                                  # exportar el build Linux (build/linux) y probarlo
godot --path . --rendering-method forward_plus -- --benchmark --preset=high
```

Resultados en `user://benchmarks/*.json` (en Linux: `~/.local/share/godot/app_userdata/Operation Black Horizon/benchmarks`).
También hay un botón **Benchmark** en el menú principal.

## Mapa de pruebas

`scenes/maps/test_range.tscn` se **genera** con `tools/generate_test_range.gd` (medidas exactas y revisables):

```bash
godot --headless --path . --script res://tools/generate_test_range.gd
godot --headless --path . --script res://tools/generate_valley.gd
```

No edites el `.tscn` a mano: cambia el generador.

## Documentación

| Documento | Contenido |
|---|---|
| [CLAUDE.md](CLAUDE.md) | Instrucciones permanentes para sesiones de IA |
| [AGENTS.md](AGENTS.md) | Roles del estudio y reglas de coordinación |
| [PROJECT_STATE.md](PROJECT_STATE.md) | Estado real, cómo continuar |
| [CHANGELOG.md](CHANGELOG.md) | Cambios por versión |
| [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md) | Diseño de juego |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Arquitectura técnica |
| [docs/NPC_AI_DESIGN.md](docs/NPC_AI_DESIGN.md) | Diseño de IA de NPC |
| [docs/MISSION_SYSTEM.md](docs/MISSION_SYSTEM.md) | Sistema de misiones |
| [docs/ART_DIRECTION.md](docs/ART_DIRECTION.md) | Dirección artística |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Hitos M0–M12 |
| [docs/TASKS.md](docs/TASKS.md) | Tareas |
| [docs/TEST_PLAN.md](docs/TEST_PLAN.md) | Plan de pruebas |
| [docs/ASSET_LICENSES.md](docs/ASSET_LICENSES.md) | Procedencia y licencias de assets |
| [docs/adr/](docs/adr/) | Decisiones de arquitectura (ADR) |
