# Diseño de IA de NPC

> **Estado:** arquitectura base (M3), percepción/navegación (M4) y escuadrón/órdenes (M5) **implementados** (§0, §4, §5;
> ADR-0011, 0012 y 0013). Civiles y §6–§7: **(diseño, no implementado)**. Arquitectura: ADR-0007.

## 0. Implementado en M3
| Pieza | Archivo | Qué hace hoy |
|---|---|---|
| `NpcAgent` | `scripts/ai/npc_agent.gd` | Cuerpo, salud por zonas, arma con la misma balística que el jugador, locomoción directa, agacharse, recarga, muerte |
| `NpcIdentity` | `scripts/ai/npc_identity.gd`, `resources/npc/*.tres` | Nombre, indicativo, facción, rol, agresividad, cautela, disciplina, lealtad, experiencia (→ reacción y puntería), relaciones |
| `Factions` | `scripts/ai/factions.gd` | Horizon (jugador), Dorrak, Sable, civiles; tabla simétrica hostil/neutral/aliado |
| `Stimulus` | `scripts/ai/stimulus.gd` | Vista/sonido/daño/radio/aliado caído. **Única vía de conocimiento** |
| `NpcMemory` | `scripts/ai/npc_memory.gd` | Contactos con última posición, certeza que decae y se olvida |
| `EmotionalState` | `scripts/ai/emotional_state.gd` | Estrés (sube con daño y amenazas, baja con el tiempo) y moral (baja con heridas y aliados caídos) |
| `UtilityBrain` | `scripts/ai/utility_brain.gd` | Elige la conducta de mayor utilidad con histéresis 0.12, cada 0.3 s desfasado |
| Conductas | `scripts/ai/behaviors/` | Patrullar, Vigilar, Investigar, Cubrirse, Atacar (apuntar/disparar/pausa/recargar), Huir |
| `CoverFinder` | `scripts/ai/cover_finder.gd` | Muestreo en anillos 3–13 m; cubierto = rayo bloqueado desde altura agachado hacia la amenaza |
| Depuración | F4 en juego, `--ai-debug` en capturas | Etiqueta sobre cada NPC: conducta, utilidades, estrés/moral, % de detección, contactos |
| `PerceptionConfig` | `scripts/ai/perception_config.gd`, `resources/ai/default_perception.tres` | Toda la afinación de vista y oído (M4) |
| `VisionSensor` | `scripts/ai/vision_sensor.gd` | Detección gradual con línea de visión (M4) |
| `NoiseEvents` | `scripts/ai/noise_events.gd` | Pasos, disparos y balas cercanas llegan a los NPC de la escena (M4) |
| Navegación | `NavigationAgent3D` en `NpcAgent` | Sigue la malla del mapa si existe (M4) |

## 1. Objetivos
- NPC creíbles y **no omniscientes**: sólo saben lo que han percibido, recordado o les han comunicado.
- Compañeros **autónomos**: se cubren, avisan, se reposicionan y se curan sin microgestión.
- Comportamiento legible: el jugador debe poder explicar por qué un NPC hizo algo (callouts, animación, posición).
- Determinismo con semilla para pruebas.
- Sin LLM en la lógica fundamental; LLM opcional sólo para diálogo/narrativa futura detrás de una interfaz.

## 2. Evaluación de arquitecturas
| Opción | A favor | En contra | Uso |
|---|---|---|---|
| Behavior Trees | Estándar, visualizables | En GDScript sin editor visual, árboles grandes y rígidos; prioridades difíciles de matizar | No como núcleo |
| Máquina de estados jerárquica (HFSM) | Simple, depurable, buena para *ejecutar* acciones con fases | Mala para *elegir* entre muchas opciones con matices | Capa de ejecución |
| Utility AI | Decisiones matizadas por contexto (peligro, munición, órdenes, personalidad), escalable | Requiere tuning y depuración visual | Capa de decisión |

**Decisión**: Utility AI elige el *objetivo de conducta* (p. ej. "buscar cobertura", "suprimir", "flanquear", "seguir al
líder", "curar a aliado", "huir") cada 0.25–0.5 s con histéresis; cada conducta se ejecuta como una HFSM pequeña
(p. ej. *Flanquear*: elegir ruta → moverse → ocupar posición → atacar). Las órdenes del jugador son **consideraciones de
alto peso**, no sustituyen el cerebro: un compañero bajo fuego directo puede retrasar una orden para cubrirse.

## 3. Componentes por NPC
| Componente | Responsabilidad |
|---|---|
| `NpcIdentity` (Resource) | Nombre, rol, facción, personalidad, experiencia, relaciones; persistente para el escuadrón |
| `Personality` (en Identity) | Agresividad, cautela, disciplina, lealtad, moral base → multiplica utilidades |
| `VisionSensor` | Cono (FOV por postura/estado), distancia según luz/niebla/clima, raycasts de oclusión escalonados, acumulación de detección (no instantánea), siluetas/movimiento aumentan detección |
| `HearingSensor` | Consume eventos de ruido (pasos con `loudness`, disparos, explosiones, voces) atenuados por distancia y oclusión |
| `Memory` | Registros de contactos: última posición conocida, tiempo, certeza que decae; amenazas inferidas; posiciones de aliados |
| `PhysicalState` | Salud/heridas (reutiliza el sistema del jugador), estamina, munición |
| `EmotionalState` | Estrés/supresión y moral (0–1) con decaimiento → afecta puntería, utilidades y voces |
| `Brain` | Utility AI + HFSM por conducta; programado por *ticks* escalonados (LOD de IA por distancia) |
| `Locomotion` | `NavigationAgent3D` + `MovementConfig` compartido con el jugador (posturas, velocidades, ruido) |
| `CoverFinder` | Consulta de puntos de cobertura (pre-marcados en el mapa + muestreo) puntuados contra amenazas conocidas |
| `Comms` | Mensajes tipados entre NPC (contacto, recargando, herido, moviéndome…) con latencia y alcance (voz/radio) |
| `FactionRelations` | Tabla facción×facción (hostil/neutral/aliado) + modificadores dinámicos (civiles) |

## 4. Percepción [implementado — M4, ADR-0012]
- Los grupos sólo enumeran candidatos; lo que el NPC sabe lo deciden los rayos y la ganancia de detección.
- Visión cada 0.2–0.45 s por NPC, desfasada. Cono de 110° (periferia hasta 180° a ¼ de velocidad), alcance 120 m de día.
- Detección gradual 0→1: más rápida cerca, de frente, con el objetivo de pie y moviéndose, y si el NPC ya está alerta
  o es veterano. **Sospecha** (≥0.35) → investigar; **confirmado** (1.0) → combate y aviso por radio.
  Referencias medidas en pruebas: de pie y quieto a 25 m, confirmado en <4 s; tumbado a 70 m, ni siquiera sospecha en 3 s.
- Oído: carrera a 30 m, trote ~16 m, paso lento 6 m, agachado 4–7 m, tumbado 3 m; un muro reduce a la mitad. Disparos a
  250 m. Una bala a ≤2 m suprime. Las pistas de oído son inexactas (error ∝ distancia).
- Búsqueda: van a la última posición conocida y revisan 3 puntos cercanos antes de olvidar.
- **(diseño, no implementado)**: luz/noche y clima (M9), vegetación que oculta, ruido de NPC aliados del jugador (M5).

### 4b. Luz y clima [implementado — M9, ADR-0017]
Ganancia y alcance de la vista se multiplican por `light_factor(luz)` (0.3 a oscuras → 1 de día) y el alcance se limita
a la visibilidad del clima. Un objetivo con linterna encendida cuenta como iluminado. La lluvia reduce el alcance de los
pasos al 60 %. Los NPC no llevan linternas (diseño, no implementado).

## 5. Escuadrón aliado [implementado — M5, ADR-0013]
- Implementado: seguir en formación (columna/cuña/línea) vigilando cada uno su sector, mantener, mover a (punto de mira),
  reagrupar, reglas de enfrentamiento (fuego libre / devolver fuego / no disparar), sanitario que cura al jugador,
  vendarse, avisos de contacto con rumbo y distancia, recargando, herido, baja y fuego amigo; nunca disparan a través
  de un aliado. Menú radial con V.
- **(diseño, no implementado)**: voz (M11), marcadores de contacto, revivir, pedir munición, cubrir sector explícito.
- Identidad persistente: experiencia (mejora reacción/puntería), relaciones (confianza con el jugador y entre ellos,
  afecta frases y disposición a cumplir órdenes arriesgadas), heridas que pasan entre misiones.

## 6. Enemigos y civiles
- Enemigos: patrullas, puestos fijos, investigación de ruidos, búsqueda en la última posición conocida, flanqueo,
  supresión, retirada por moral baja, rendición ocasional.
- Civiles [parcial — M7, ADR-0015]: caminan por rutas, entran en pánico ante disparos oídos (60 % del alcance de un
  disparo), balas cercanas o heridas, y huyen al refugio más cercano que no esté hacia el peligro (`PanicBehavior`).
  **(diseño, no implementado)**: trabajar, informar al enemigo o al jugador según la confianza de la facción.

## 7. Interfaz opcional de IA generativa (futuro)
```gdscript
# Diseño: no implementado.
class_name DialogueProvider extends RefCounted
func request_line(context: Dictionary) -> String   # contexto: hablante, situación, relación, evento
```
- Implementación por defecto: `TemplateDialogueProvider` (tablas de frases locales, offline).
- Un proveedor generativo sólo podría producir **texto/voz**, nunca decisiones; con timeout y fallback a plantillas.

## 8. Rendimiento
Presupuesto inicial: 20 NPC activos ≤ 2 ms/frame de IA en la GTX 1650 objetivo (CPU). LOD de IA: ticks de cerebro
0.25 s cerca, 1 s lejos; visión cada 0.1–0.5 s según distancia.

## 9. Pruebas previstas
Escenarios headless con semilla: "el NPC no detecta al jugador detrás de un muro", "oye pasos de carrera a 20 m pero no
de paso lento", "busca en la última posición conocida", "el compañero se cubre al recibir fuego aunque tenga orden de
seguir".
