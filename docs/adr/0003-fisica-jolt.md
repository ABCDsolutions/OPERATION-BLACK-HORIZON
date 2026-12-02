# ADR-0003: Jolt Physics

- Estado: Aceptado (2026-12-02)

## Contexto
Godot 4.4+ integra Jolt como motor 3D opcional; es más rápido y estable que GodotPhysics3D en escenas con muchos cuerpos.

## Decisión
`physics/3d/physics_engine = "Jolt Physics"`, 60 ticks/s.

## Consecuencias
- `CharacterBody3D` y consultas de forma/rayo funcionan igual (verificado por la suite de integración).
- Observado en cada ejecución de la suite headless (no en partidas normales): aviso interno "job system exceeded the maximum number of jobs" (no afecta a resultados).
  Vigilar; si se repite en juego real, reportar upstream o volver a GodotPhysics3D con ADR nuevo.
