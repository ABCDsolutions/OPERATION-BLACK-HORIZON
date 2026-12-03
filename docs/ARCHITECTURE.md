# Arquitectura

> Motor: Godot 4.5.1 (GDScript). Física: Jolt. Renderer por defecto: Forward+ (provisional, ver ADR-0002).

## 1. Principios
- **Composición** de nodos y `Resource` de datos; herencia sólo donde hay "es-un" claro.
- **Lógica pura separada** (`RefCounted`/`Resource`, sin nodos) → pruebas unitarias rápidas.
- **Entrada desacoplada**: los controladores consumen *intenciones* (`PlayerIntent`), no dispositivos. Tests, demos y (en
  el futuro) la IA pueden producir la misma intención.
- **Autoloads mínimos** (hoy: `InputBindings`, `GameSettings`). Cualquier autoload nuevo requiere ADR.
- **Señales hacia fuera**, llamadas directas hacia dentro.

## 2. Mapa de carpetas
```
scripts/core/        Autoloads y utilidades transversales (settings, input, automatización dev)
scripts/player/      Controlador FPS y su lógica pura (config, estamina, matemáticas, intención)
scripts/world/       Entorno, brújula, calidad gráfica de escena
scripts/ui/          HUD, menús, estilo
scripts/ai/          (M3+) IA de NPC
scripts/combat/      (M2) armas, balística, daño
scripts/missions/    (M6) MissionManager y recursos de misión
scripts/inventory/   (M2) inventario y equipo
scripts/base/        (M8) base de operaciones: Loadout, Roster (puro), BaseSession (+ guardado JSON, M10)
scripts/campaign/    (M10) CampaignData
scenes/…             Escenas por dominio; maps/ contiene mapas (test_range generado)
resources/…          Datos configurables (.tres)
tests/unit|integration  Pruebas headless; tests/run_tests.gd es el runner
tools/               Generadores, scripts de pruebas y benchmark
docs/                Diseño, arquitectura, ADR
```

## 3. Sistemas implementados (M1–M4)

### 3.1 Jugador
```
Player (CharacterBody3D, PlayerController)        capa 2, máscara 1|4 (mundo y NPC)
├── CollisionShape3D (CapsuleShape3D, altura variable por postura; origen del cuerpo = pies)
├── Head (Node3D, altura de ojos; pitch)
│   └── LeanPivot (Node3D; desplazamiento/rol de inclinación)
│       └── Camera3D (balanceo/respiración/FOV cosméticos en _process)
│           └── WeaponHolder → Weapon (creado en ejecución desde WeaponData)
├── HealthComponent (zonas, sangrado, lesiones)
└── Equipment (PlayerEquipment: inventario, disparo, apuntado, vendaje, interacción, carga)
```
Orden por frame de física: `PlayerController` (intención → posturas → movimiento → `move_and_slide`) →
`PlayerEquipment.physics_step` → limpiar disparadores. El equipo escribe modificadores en el controlador
(`speed_multiplier`, `sprint_allowed`, `fov_multiplier`, `look_multiplier`, `config.load_kg`, `alive`).
- `PlayerController` (`scripts/player/player_controller.gd`): cada `_physics_process` → lee `PlayerIntent`
  (de `Input` si `input_enabled`) → posturas → estado de carrera → velocidad horizontal con inercia
  (`MovementMath.approach_horizontal`) → gravedad/salto → `move_and_slide` → altura de postura, estamina, aterrizajes,
  pasos, inclinación.
- Señales públicas: `stance_changed(stance)`, `jumped`, `landed(impact_speed)`, `footstep(world_position, loudness)`.
- API pública: `look(delta_deg)`, `request_stance(stance) -> bool`, `has_room_for(height) -> bool`, `target_velocity()`,
  propiedades `intent`, `stamina`, `stance`, `walk_mode`, `is_sprinting`, `lean_amount`, `config`.
- `MovementConfig` (Resource): todo el tuning de locomoción. `resources/player/default_movement.tres`.
- `StaminaModel` (RefCounted): estamina, agotamiento y señales `exhausted`/`recovered`.
- Comprobación de espacio al cambiar de postura: consulta de forma (cápsula) con `PhysicsDirectSpaceState3D`.

### 3.2 Combate (M2, ADR-0010)
| Pieza | Tipo | Papel |
|---|---|---|
| `WeaponData` | Resource | Todo lo configurable de un arma (`resources/weapons/*.tres`) |
| `WeaponState` | RefCounted | Munición, recámara, modos, cadencia, recarga táctica/vacía |
| `Ballistics` | estático | Trayectoria por segmentos, caída, arrastre, penetración, dispersión |
| `Weapon` | Node3D | Modelo procedural en primera persona, animación, fogonazo, audio |
| `HealthComponent` | Node | Salud por zonas, sangrado, vendaje, lesiones, caída, muerte |
| `HitZone` | StaticBody3D | Parte del cuerpo que recibe impactos (capa 3) |
| `Inventory` | RefCounted | Armas, cargadores individuales, vendas, peso |
| `ImpactEffects` | estático | Marcas de impacto (máx. 96) y sonidos |
| `TargetDummy` | Node3D | Diana humanoide con zonas, cae y se levanta |
| `Door`, `AmmoCrate`, `WeaponRack` | cuerpos | Interactuables: `prompt(user)` + `interact(user)` |

Señales nuevas para la IA: `PlayerEquipment.gunshot(posición, ruido)` (junto a `PlayerController.footstep`).

### 3.2b NPC (M3, ADR-0011)
```
Npc (CharacterBody3D, NpcAgent)          capa 4, máscara 1|2|4; construido en _ready desde NpcIdentity
├── CollisionShape3D (cápsula)
├── HealthComponent                      señal attacked(source, pos, dir) → Stimulus DAMAGE
├── HumanoidBody (Node3D)                HitZone por parte del cuerpo (capa 3), se agacha
└── Label3D de depuración (F4)
```
Lógica pura (RefCounted): `Factions`, `Stimulus`, `NpcMemory`, `EmotionalState`, `UtilityBrain`, `NpcBehavior` y conductas.
`CoverFinder` hace consultas de rayos. Detalle en NPC_AI_DESIGN.md §0.

Misiones (M6, ADR-0014): `scripts/mission/` — `MissionData`/`ObjectiveData`/`SpawnGroupData`/`MissionEventData`
(Resources), `MissionState` y `MissionReport` (puros), `MissionManager` (nodo del mapa) y `MissionObject`. UI en
`MissionScreens` y el HUD. Los mapas exponen anclas bajo un nodo `Anchors`.

Escuadrón (M5, ADR-0013): `Squad` (nodo hijo del jugador) + conductas `FollowBehavior`, `HoldPositionBehavior`,
`HealLeaderBehavior` que se añaden al cerebro de los miembros; `BandageBehavior` común. `OrderWheel` (HUD) da las órdenes.

Percepción (M4, ADR-0012): `VisionSensor` (por NPC, rayos de línea de visión) y `NoiseEvents` (estático: el jugador y los
NPC lo llaman al dar pasos, disparar o pasar una bala cerca). Afinación en `PerceptionConfig`. Navegación con
`NavigationAgent3D` sobre la `NavigationRegion3D` "Navigation" que hornea el generador del mapa.

### 3.3 Configuración y entrada
- `GameSettings` (autoload): presets Baja/Media/Alta/Ultra (MSAA, FXAA, escala 3D con FSR 1, atlas de sombras, LOD), FOV,
  sensibilidad, invertir Y, pantalla completa, vsync, balanceo de cámara; persistencia en `user://settings.cfg`.
  Emite `changed`; `EnvironmentQuality` (en el `WorldEnvironment` de cada mapa) aplica SSAO/SSIL/glow/niebla volumétrica/
  cascadas y distancia de sombra.
- `InputBindings` (autoload): registra acciones por código (revisables en diffs, futuras reasignaciones).

### 3.4 UI
`Hud` (cinta de brújula, estamina, postura, diagnóstico F3), `PauseMenu` (pausa el árbol, `PROCESS_MODE_ALWAYS`),
`SettingsPanel` (compartido por menú y pausa), menú principal. UI construida por código con `UiStyle` (sin assets de tema).

### 3.5 Herramientas de desarrollo
- `DevAutomation` (nodo en mapas): `--benchmark`, `--screenshot`, `--view`, `--weapon`, `--aim`, `--ai-debug`, `--preset`, `--duration`. `WorldConditions` lee `--hour=` y `--weather=` (0–3).
- `tools/generate_sfx.py`: genera los efectos de sonido provisionales (síntesis determinista, numpy).
- `tools/map_builder.gd`: base común de los generadores (materiales, cajas, cuñas, muros, NPC, marcadores, navmesh).
- `tools/generate_test_range.gd` y `tools/generate_valley.gd`: generan el campo de pruebas y el mapa "Valle Seco" de forma determinista.
- `tests/run_tests.gd` + `tools/run_tests.sh`: runner propio (ADR-0006).

## 4. Capas de colisión
| Capa | Uso |
|---|---|
| 1 | Mundo estático |
| 2 | Jugador |
| 3 | Zonas de impacto (`HitZone`: dianas y NPC). Las balas consultan 1\|2\|3 |
| 4 | Cuerpos de NPC (cápsula de movimiento; las balas no la consultan) |
| 5 | Interactuables (puertas, cajas, armeros) |
| 6 | Oclusión de visión de IA (M4, si hace falta separar) |

## 5. Arquitectura prevista (diseño, no implementado)
- **Misiones (M6)**: ver MISSION_SYSTEM.md: `MissionManager` independiente del mapa; misiones como `Resource`.
- **Persistencia (M10)**: `SaveService` con `ConfigFile`/JSON versionado en `user://saves/`.
- **Eventos globales**: sólo si aparecen ≥3 sistemas que necesitan escucharse sin conocerse (ADR-0004).
