# Sistema de misiones

> **Estado: implementado en M6** (ADR-0008 y ADR-0014): datos, objetivos REACH/ELIMINATE/INTERACT/DEFEND_FOR/SURVIVE_FOR/
> AVOID_DETECTION, eventos, grupos con semilla, briefing, objetivos en HUD y brújula, informe. **(diseño, no
> implementado)**: ESCORT_TO, COLLECT múltiple, condiciones genéricas `ConditionData`, recompensas, clima/hora en las
> variaciones y selección de equipo. Misión de ejemplo: `resources/missions/ejercicio_cerrojo.tres`.

## 1. Requisitos
- `MissionManager` independiente del mapa: un mapa expone *anclas* (zonas, puntos, spawns) y la misión las referencia
  por nombre. La misma misión puede montarse en varios mapas que tengan las anclas necesarias.
- Misiones como datos (`Resource`) → nuevas misiones sin tocar la lógica.
- Cada misión: briefing, objetivos (principales/secundarios), eventos, condiciones de éxito/fracaso, recompensas, informe.
- Variación procedural reproducible con **semilla** (`RandomNumberGenerator.seed`), mostrada en el informe y aceptada por
  línea de comandos (`--seed=`).

## 2. Modelo de datos (borrador)
```
MissionData (Resource)
  id, title, type (RECON | RESCUE | DEFENSE | PATROL | ESCORT | RETRIEVAL | EVAC | INVESTIGATION | SURVIVAL | INFILTRATION)
  briefing: BriefingData (texto, mapa, intel, equipo sugerido)
  required_anchors: PackedStringArray
  objectives: Array[ObjectiveData]
  events: Array[MissionEventData]
  failure_conditions: Array[ConditionData]
  rewards: RewardData
  variation: VariationData

ObjectiveData: id, text, kind (REACH | ELIMINATE | INTERACT | DEFEND_FOR | ESCORT_TO | COLLECT | SURVIVE_FOR | AVOID_DETECTION),
               target_anchor, params, primary: bool, hidden: bool, depends_on: PackedStringArray
MissionEventData: trigger (ConditionData) → actions (spawn_group, radio_message, set_weather, reveal_objective, …)
ConditionData: kind (OBJECTIVE_DONE | TIMER | AREA_ENTERED | NPC_DEAD | DETECTED | SQUAD_LOSSES ≥ n | …), params
VariationData: pools de spawns por ancla, rangos de cantidad, hora/clima posibles, objetivos opcionales sorteables
```

## 3. Flujo
Base: briefing + selección de equipo (M8, `operations_base.tscn`) → carga de mapa → `MissionManager.start(mission, seed)` → resuelve variaciones →
instancia grupos → evalúa objetivos/condiciones por señales (no por polling cada frame) → extracción → `MissionReport`
(objetivos, bajas, civiles, munición, tiempo, semilla, recompensas) → progresión persistente (M10).

## 4. Tipos de misión → objetivos base
| Tipo | Núcleo |
|---|---|
| Reconocimiento | REACH puntos de observación + INTERACT (marcar) sin detección opcional |
| Rescate | REACH + INTERACT (rehén) + ESCORT_TO extracción |
| Defensa | DEFEND_FOR zona durante N oleadas/tiempo |
| Patrulla | REACH secuencia de waypoints, eventos aleatorios |
| Escolta | ESCORT_TO con NPC/convoy a pie |
| Recuperación | COLLECT objeto(s) + extracción |
| Evacuación | Reunir civiles + ESCORT_TO punto de evacuación |
| Investigación | INTERACT pistas → revela objetivos ocultos |
| Supervivencia | SURVIVE_FOR con recursos limitados |
| Infiltración | AVOID_DETECTION + INTERACT objetivo + salir |

## 5. Pruebas previstas
Simulación headless de misiones con semillas fijas: mismas semillas → mismos spawns; condiciones de fracaso disparan;
el informe refleja los objetivos cumplidos.
