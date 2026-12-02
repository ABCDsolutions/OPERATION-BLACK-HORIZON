# ADR-0014: Sistema de misiones (M6)

- Estado: Aceptado (2026-12-02). Concreta ADR-0008.

## Contexto
ADR-0008 fijó la dirección (misiones como `Resource`, anclas en el mapa, semillas). Había que decidir cómo se evalúan
los objetivos, cómo arranca una misión y qué parte se prueba sin escena.

## Decisión
- **Datos**: `MissionData` (briefing, inteligencia, objetivos, grupos de aparición, eventos, bajas máximas, tiempo
  límite), `ObjectiveData` (REACH, ELIMINATE, INTERACT, DEFEND_FOR, SURVIVE_FOR, AVOID_DETECTION; principal/secundario,
  oculto, dependencias), `SpawnGroupData` (identidades, cantidad, puntos = hijos de un ancla, ruta, punto de reunión),
  `MissionEventData` (disparador `start` / `done:<id>` / `time:<s>` → mensaje, revelar objetivo, hacer aparecer grupo).
  Los `.tres` viven en `resources/missions/`.
- **`MissionState` (RefCounted puro)** decide estados (bloqueado/activo/cumplido/fallido) y resultado; probado sin escena.
- **`MissionManager` (Node en la escena del mapa, no autoload)**: inactivo salvo que se haya pedido una misión
  (`MissionManager.request(m, seed)` desde el menú o `--mission=<id> --seed=N`). Busca anclas por nombre bajo `Anchors`
  o en todo el mapa. Hechos por señales (muertes, detección `NpcAgent.spotted`, objeto usado, muerte del jugador) y
  comprobación de zonas a 4 Hz (distancias baratas, no física).
- **Semilla**: toda aleatoriedad de la misión usa su `RandomNumberGenerator`; la semilla sale en el briefing y en el
  informe, y "Repetir" vuelve a jugar con la misma.
- **Informe** (`MissionReport`): resultado, motivo, duración, objetivos, bajas, disparos, detección; se imprime como
  `MISSION_REPORT {json}` para automatización.
- **UI**: `MissionScreens` (briefing y informe con el juego en pausa; se omiten en headless y capturas), objetivos en el
  HUD y marcador del objetivo en la brújula.

## Consecuencias
- Un mapa sin misión sigue siendo jugable (campo libre).
- Escoltas, rehenes y civiles (RESCUE/ESCORT/EVAC) necesitan NPC que sigan a alguien que no sea el jefe: se añadirán
  cuando haya una misión que los use (M7+).
- Sin persistencia ni recompensas todavía (M8/M10).
