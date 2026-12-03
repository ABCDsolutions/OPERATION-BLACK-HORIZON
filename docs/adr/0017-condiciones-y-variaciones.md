# ADR-0017: Hora, clima y variaciones por semilla (M9)

- Estado: Aceptado (2026-12-02).

## Contexto
M9 pide operaciones rejugables: hora del día, clima, variaciones procedurales y eventos dinámicos. Deben influir en el
juego (no sólo en el cielo), ser reproducibles por semilla y no romper misiones ni pruebas existentes.

## Decisión
- **`Conditions` (Resource puro)**: hora (0–24) y clima (despejado, nublado, lluvia, niebla). De ahí salen luz (0.12 de
  noche con luna → 1 de día), visibilidad (600/500/220/80 m), factor de oído (lluvia 0.6 para pasos) y los parámetros de
  presentación (sol/luna, cielo, niebla). Todo probado sin escena.
- **`WorldConditions` (nodo en cada mapa, grupo `world_conditions`)** aplica `Conditions` al `WorldEnvironment` y al
  sol, y crea la lluvia (partículas que siguen a la cámara; no en headless). `WorldConditions.of(nodo)` es la consulta de
  la IA; sin nodo, día despejado. `--hour=` y `--weather=` fuerzan valores para capturas.
- **Percepción**: la luz escala la ganancia de vista y el alcance (`PerceptionConfig.light_factor`, mínimo 0.3 a
  oscuras) y la visibilidad del clima lo limita (`effective_range`). Un objetivo con la **linterna** encendida (`L`,
  `PlayerController.flashlight_on`) cuenta como iluminado. La lluvia acorta el alcance de los pasos.
- **Misión**: `MissionData.hours` y `weathers` son las opciones; la semilla elige. **Variantes**: cualquier nodo del
  grupo `variant_set` conserva un hijo elegido por semilla (el primero si no hay misión). **Eventos**:
  `MissionEventData.chance` (si ocurre), `time_jitter` (cuándo) y `set_weather` (cambiar el clima).
- Cada aspecto usa su propio flujo aleatorio derivado de la semilla (`variants`, `conditions`, `events`), así añadir una
  variación no reordena las demás ni los refuerzos ya existentes.

## Consecuencias
- La hora no avanza durante la operación (simplificación).
- Sin visión nocturna ni bengalas; la linterna es la única fuente de luz del jugador.
- La vegetación sigue sin dar ocultación parcial (sólo bloquea la línea de visión con su colisión).
