# ADR-0011: Estructura del NPC (M3)

- Estado: Aceptado (2026-12-02). Concreta ADR-0007 para M3; no lo sustituye.

## Contexto
ADR-0007 fija la dirección (Utility AI + HFSM + componentes). Para M3 había que decidir cómo se reparte en nodos/clases,
cómo se comunican los NPC sin percepción todavía (M4), y cómo se reutiliza el combate de M2 sin duplicarlo.

## Decisión
- **`NpcAgent` (CharacterBody3D) se construye a sí mismo** en `_ready` (cápsula, `HealthComponent`, `HumanoidBody`,
  `WeaponState`, `Inventory`, audio, etiqueta de depuración). La escena `scenes/npc/npc.tscn` sólo tiene el script; el
  tuning vive en `NpcIdentity` (Resource) y `WeaponData`/`MovementConfig` existentes.
- **Lógica pura en `RefCounted`** testeable sin escena: `Factions`, `Stimulus`, `NpcMemory`, `EmotionalState`,
  `UtilityBrain`, conductas (`NpcBehavior` y derivadas). Sólo `NpcAgent`, `HumanoidBody` y `CoverFinder` (consultas de
  física) dependen del árbol.
- **El único canal de conocimiento es `receive_stimulus(Stimulus)`**: daño recibido (con posición del tirador estimada con
  error), radio de aliados (alcance 45 m), aliado caído. En M4 los sensores de vista/oído producirán más `Stimulus`;
  el cerebro no cambia. Nada de buscar al jugador por grupo para decidir.
- **Conducta = HFSM pequeña** (fases dentro de la clase de conducta). El cerebro evalúa cada `think_interval` (0.3 s,
  desfasado aleatoriamente por NPC) con histéresis 0.12.
- **Locomoción directa** (dirección + `move_and_slide` + detección de atasco) en M3. `NavigationAgent3D` llega en M4:
  sólo cambiará `move_to`/`_locomotion`.
- **Cuerpo**: `HumanoidBody` crea zonas `HitZone` (capa 3) y las comparte con la diana; el jugador recibe impactos por
  altura (cabeza/torso/piernas) en `PlayerController.on_bullet_hit` sin zonas físicas propias.
- **Capa 4 = cuerpos de NPC** (cápsula de movimiento). Las balas no la consultan (golpean las zonas de capa 3).
- `HealthComponent.attacked(source, pos, dir)` es la señal que convierte un impacto en estímulo.

## Consecuencias
- Probar un NPC = instanciar la escena, asignar identidad y semilla, inyectar estímulos: 11 escenarios de integración.
- Sin navegación real, un NPC puede quedarse atascado en geometría compleja (detecta atasco y abandona el movimiento).
- Los NPC no ven ni oyen todavía: un jugador que no dispara es invisible para ellos (correcto hasta M4).
