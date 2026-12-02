# ADR-0010: Combate — balística por segmentos, armas como datos, salud por zonas

- Estado: Aceptado (2026-12-02)

## Contexto
M2 necesita disparos creíbles (caída, pérdida de energía, penetración de materiales finos), tres armas ficticias
configurables, daño por zonas con consecuencias y una base reutilizable por los NPC (M3+).

## Decisión
- **Balística por segmentos resuelta al instante** (`Ballistics.trace`): la bala se integra a 120 Hz con gravedad y
  arrastre lineal, y cada paso es un raycast. Sin nodos-proyectil: barato, determinista y testeable. Coste: ~1 raycast
  por cada 7 m de vuelo; un disparo a 600 m son ≈ 80 raycasts (aceptable para cadencias de infantería; revisar con 20 NPC).
- **Penetración**: el cuerpo golpeado declara `set_meta("material", ...)`; el espesor se mide con un rayo de vuelta desde
  0.6 m detrás del impacto. Coste = espesor × resistencia del material; la bala sigue con la potencia restante.
  Las `HitZone` (carne) siempre detienen la bala.
- **Armas = `WeaponData` (.tres)**: cadencia, modos, balística, dispersión, retroceso, manejo, modelo y sonido.
  `WeaponState` (RefCounted) lleva munición, cadencia y recarga; `Weapon` (Node3D) es el modelo en primera persona;
  `PlayerEquipment` aplica las reglas (disparo, retroceso, apuntado, vendaje, interacción, carga).
- **Cargadores individuales**: cada cargador conserva sus balas; la recarga táctica guarda el cargador parcial y mantiene
  la bala en recámara (30+1). Sin contador exacto en el HUD: estimación al comprobar (T) o al recargar.
- **Salud por zonas** (`HealthComponent`): multiplicadores (cabeza ×4, torso ×1, brazos ×0.6, piernas ×0.7), sangrado
  sobre umbral, vendaje que lo detiene, lesiones de piernas (velocidad) y brazos (balanceo). Sin regeneración.
- Capas: 1 mundo, 2 jugador, 3 zonas de impacto, 5 interactuables (ver ARCHITECTURE.md §4).
- **Orden de actualización**: `PlayerController._physics_process` llama a `PlayerEquipment.physics_step` tras la
  locomoción y antes de limpiar los disparadores de `PlayerIntent` (los hijos procesan después del padre en Godot, así que
  un `_physics_process` propio del equipo vería los disparadores ya borrados).

## Consecuencias
- Los NPC (M3) reutilizarán `WeaponData`, `WeaponState`, `Ballistics` y `HealthComponent`; sólo cambia quién apunta.
- La animación del arma es procedural (sin esqueleto). Habrá que sustituir el modelo greybox en M11.
- La mira telescópica se representa como superposición 2D (sin render-to-texture) por rendimiento.
