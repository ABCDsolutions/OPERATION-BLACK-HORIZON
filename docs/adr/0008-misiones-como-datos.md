# ADR-0008: Misiones como Resources, MissionManager independiente del mapa, semillas

- Estado: Aceptado como dirección de diseño (2026-12-02); implementación en M6

## Decisión
`MissionData` y sub-recursos describen briefing, objetivos, eventos, condiciones, recompensas y variaciones. Los mapas
exponen anclas con nombre; el `MissionManager` (nodo de escena de misión, no autoload) monta la misión sobre cualquier mapa
que tenga las anclas. Toda aleatoriedad pasa por un `RandomNumberGenerator` con semilla registrada en el informe.

## Consecuencias
Nuevas misiones = nuevos `.tres`. Pruebas de misión headless reproducibles por semilla.
