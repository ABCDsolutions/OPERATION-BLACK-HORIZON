# ADR-0015: Mapa de la vertical slice y civiles (M7)

- Estado: Aceptado (2026-12-02). Amplía ADR-0009 (mapas generados) y ADR-0011 (NPC).

## Contexto
M7 pide un mapa semirrural de ~400×400 m con aldea, granja, bosque y colinas, 12 enemigos en varios grupos, 3 compañeros,
5 civiles que reaccionen a los disparos y una operación completa. El generador del campo de pruebas ya tenía las piezas
(cajas, cuñas, muros con huecos, horneado de la malla), pero dentro de un único script.

## Decisión
- **`tools/map_builder.gd`**: base común (materiales greybox, entorno, `box`, `wedge`, muros con hueco/puerta, NPC,
  marcadores, horneado de navegación, guardado). `generate_test_range.gd` y `generate_valley.gd` la extienden; el campo
  de pruebas se regenera byte a byte idéntico. Es el segundo uso real que justifica la base.
- **`tools/generate_valley.gd` → `scenes/maps/valley.tscn`** ("Valle Seco"): suelo de 400×400 m, carretera norte–sur,
  aldea de 8 casas con puertas y ventanas, control en la entrada norte, granja con granero, loma de observación al sur,
  colina con torre de vigilancia al noroeste, muros de piedra entre campos. Árboles y arbustos con `MultiMeshInstance3D`
  (una llamada de dibujo por tipo) y colisión simple por tronco; los arbustos tienen una caja de colisión que tapa la vista y bloquea el paso.
  Malla de navegación horneada en el generador como en ADR-0012.
- **Civiles** = `NpcAgent` con facción `CIVILIAN`, rol `CIVILIAN` y sin arma. Una sola conducta nueva, **`PanicBehavior`
  ("Refugiarse")**: corre al refugio más cercano (marcadores del grupo `refuge`) que no esté hacia el peligro y se agacha
  allí mirando hacia él. Entran en pánico por disparos oídos (60 % del alcance auditivo de un disparo), balas cercanas o
  al ser heridos; el pánico dura 45 s. No informan a ningún bando todavía.
- **Penalización**: `MissionManager` cuenta civiles muertos (en el informe) y falla la misión al llegar a
  `MissionData.max_civilian_casualties` (0 = sin límite).
- **Operación Valle Seco** (`resources/missions/operacion_valle_seco.tres`): observar desde la loma (+ secundario sin ser
  detectado) → expulsar a la milicia de la aldea y recuperar el libro de claves → se revela el granero (y la granja como
  secundario) → al registrarlo llega una fuerza de reacción variable por semilla → extracción al sureste.

## Consecuencias
- Nuevos mapas = nuevo `generate_*.gd` sobre `map_builder.gd`; la CI comprueba que la escena generada coincide.
- El mapa grande añade un recorrido de benchmark (`MAP=valley tools/benchmark.sh`); su coste real en la GTX 1650 está
  sin medir.
- Rutinas civiles complejas (trabajar, informar al enemigo o al jugador según confianza) siguen en diseño.
- La vegetación no reduce todavía la detección más allá de bloquear la línea de visión con su colisión (M9).
