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
scenes/…             Escenas por dominio; maps/ contiene mapas (test_range generado)
resources/…          Datos configurables (.tres)
tests/unit|integration  Pruebas headless; tests/run_tests.gd es el runner
tools/               Generadores, scripts de pruebas y benchmark
docs/                Diseño, arquitectura, ADR
```

## 3. Sistemas implementados (M1)

### 3.1 Jugador
```
Player (CharacterBody3D, PlayerController)        capa 2, máscara 1
├── CollisionShape3D (CapsuleShape3D, altura variable por postura; origen del cuerpo = pies)
└── Head (Node3D, altura de ojos; pitch)
    └── LeanPivot (Node3D; desplazamiento/rol de inclinación)
        └── Camera3D (balanceo/respiración/FOV cosméticos en _process)
```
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

### 3.2 Configuración y entrada
- `GameSettings` (autoload): presets Baja/Media/Alta/Ultra (MSAA, FXAA, escala 3D con FSR 1, atlas de sombras, LOD), FOV,
  sensibilidad, invertir Y, pantalla completa, vsync, balanceo de cámara; persistencia en `user://settings.cfg`.
  Emite `changed`; `EnvironmentQuality` (en el `WorldEnvironment` de cada mapa) aplica SSAO/SSIL/glow/niebla volumétrica/
  cascadas y distancia de sombra.
- `InputBindings` (autoload): registra acciones por código (revisables en diffs, futuras reasignaciones).

### 3.3 UI
`Hud` (cinta de brújula, estamina, postura, diagnóstico F3), `PauseMenu` (pausa el árbol, `PROCESS_MODE_ALWAYS`),
`SettingsPanel` (compartido por menú y pausa), menú principal. UI construida por código con `UiStyle` (sin assets de tema).

### 3.4 Herramientas de desarrollo
- `DevAutomation` (nodo en mapas): `--benchmark`, `--screenshot`, `--view`, `--preset`, `--duration`.
- `tools/generate_test_range.gd`: genera el mapa de pruebas de forma determinista.
- `tests/run_tests.gd` + `tools/run_tests.sh`: runner propio (ADR-0006).

## 4. Capas de colisión
| Capa | Uso |
|---|---|
| 1 | Mundo estático |
| 2 | Jugador |
| 3 | NPC (M3) |
| 4 | Proyectiles / trazas (M2) |
| 5 | Interactuables (M2) |
| 6 | Oclusión de visión de IA (M4, si hace falta separar) |

## 5. Arquitectura prevista (diseño, no implementado)
- **Combate (M2)**: `WeaponData` (Resource) + `Weapon` (nodo) + `HitscanBallistics` (pura) + `Damageable`/`HealthComponent`
  con zonas. Disparos emiten "ruido" para la IA igual que los pasos.
- **Interacción (M2)**: `Interactable` (componente) + raycast del jugador en capa 5.
- **NPC (M3–M5)**: ver NPC_AI_DESIGN.md: `NpcAgent` (CharacterBody3D) compuesto por componentes (`Perception`, `Memory`,
  `Brain` Utility+HFSM, `Locomotion` con `NavigationAgent3D`, `Comms`), reutilizando `MovementConfig`.
- **Misiones (M6)**: ver MISSION_SYSTEM.md: `MissionManager` independiente del mapa; misiones como `Resource`.
- **Persistencia (M10)**: `SaveService` con `ConfigFile`/JSON versionado en `user://saves/`.
- **Eventos globales**: sólo si aparecen ≥3 sistemas que necesitan escucharse sin conocerse (ADR-0004).
