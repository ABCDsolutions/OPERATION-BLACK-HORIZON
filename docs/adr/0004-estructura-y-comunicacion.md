# ADR-0004: Estructura, autoloads mínimos y comunicación por señales

- Estado: Aceptado (2026-12-02)

## Decisión
- Estructura de carpetas de la especificación, en la raíz del repositorio (el repo *es* el proyecto Godot).
  Se añade `scripts/ui/` (no estaba en la propuesta) para separar UI de mundo.
- Autoloads permitidos hoy: `InputBindings`, `GameSettings`. Uno nuevo requiere ADR.
- Comunicación: señales hacia fuera, llamadas directas hacia dentro. **No** se crea un EventBus global todavía:
  se introducirá cuando ≥ 3 sistemas necesiten escucharse sin conocerse (probable en M4 para ruido/percepción o M6 para misiones).
- Datos de tuning en `Resource` (`resources/`).

## Consecuencias
Menos acoplamiento oculto y más fácil de testear; algunos nodos buscan al jugador por grupo `player` (aceptable para UI/herramientas,
**prohibido** para decisiones de IA: ver NPC_AI_DESIGN.md).
