# AGENTS.md — Organización del estudio

El proyecto se trabaja como un estudio pequeño con roles especializados. Cada rol tiene una definición de
subagente en `.claude/agents/<rol>.md` que Claude Code puede invocar. Cualquier herramienta de IA (Claude Code u otra)
debe respetar estas reglas además de [CLAUDE.md](CLAUDE.md).

## Roles y propiedad de archivos

| Rol | Subagente | Responsable de | Archivos que "posee" |
|---|---|---|---|
| Game Director | `game-director` | Visión, coherencia, prioridades, aceptar hitos | `docs/GAME_DESIGN.md` (sección visión), `docs/ROADMAP.md` |
| Game Designer | `game-designer` | Mecánicas, progresión, tuning, diversión | `docs/GAME_DESIGN.md`, `resources/**/*.tres` de tuning |
| Technical Architect | `technical-architect` | Arquitectura, ADR, límites entre sistemas | `docs/ARCHITECTURE.md`, `docs/adr/`, `project.godot`, `scripts/core/` |
| Gameplay Programmer | `gameplay-programmer` | Jugador, armas, inventario, salud, interacción | `scripts/player/`, `scripts/combat/`, `scripts/inventory/`, `scenes/player/`, `scenes/weapons/` |
| AI Engineer | `ai-engineer` | Percepción, memoria, decisiones, escuadrón | `scripts/ai/`, `scenes/npc/`, `docs/NPC_AI_DESIGN.md` |
| Level Designer | `level-designer` | Mapas, flujo, coberturas, navegación | `scenes/maps/`, `tools/generate_*.gd`, `scripts/world/` |
| Art Director | `art-director` | Estética, materiales, iluminación, assets, licencias | `assets/`, `docs/ART_DIRECTION.md`, `docs/ASSET_LICENSES.md` |
| Narrative Designer | `narrative-designer` | Mundo, facciones, personajes, briefings | `docs/GAME_DESIGN.md` (sección narrativa), `resources/missions/` (textos) |
| QA Engineer | `qa-engineer` | Pruebas, regresiones, plan de pruebas | `tests/`, `docs/TEST_PLAN.md` |
| Performance Engineer | `performance-engineer` | Presupuestos, benchmark, perfiles gráficos | `scripts/core/game_settings.gd` (presets), `tools/benchmark.sh`, `scripts/core/dev_automation.gd` |

## Reglas de coordinación
1. **Un archivo, un dueño por tarea.** Antes de editar un archivo de otro rol, la tarea en `docs/TASKS.md` debe nombrarlo.
2. **Sin ediciones concurrentes**: si se lanzan subagentes en paralelo, cada uno trabaja sobre conjuntos de archivos disjuntos
   (o en worktrees distintos) y el coordinador integra.
3. `PROJECT_STATE.md`, `CHANGELOG.md` y `docs/TASKS.md` los actualiza **sólo el coordinador** de la sesión al cerrar trabajo.
4. Cambios en interfaces compartidas (señales del jugador, `MovementConfig`, `GameSettings`, futuras interfaces de IA/misiones)
   requieren nota en ARCHITECTURE.md y, si son estructurales, un ADR.
5. QA valida antes de dar un hito por cerrado; el Game Director decide si se acepta.
6. Ningún agente declara resultados de pruebas que no haya ejecutado.

## Flujo típico de una tarea
1. Leer PROJECT_STATE.md y la tarea en TASKS.md.
2. Diseñar (documento de diseño / ADR si aplica) → implementar → pruebas → ejecutar el juego → actualizar docs → commit.
