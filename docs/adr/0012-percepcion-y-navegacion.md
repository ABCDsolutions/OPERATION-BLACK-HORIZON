# ADR-0012: Percepción y navegación de NPC (M4)

- Estado: Aceptado (2026-12-02). Amplía ADR-0011.

## Contexto
En M3 los NPC sólo sabían lo que les llegaba por daño o radio, y se movían en línea recta. M4 debía darles vista, oído y
navegación sin romper la regla de ADR-0011 (los estímulos son la única fuente de conocimiento) y sin presupuestos de CPU
que no quepan con 20 NPC.

## Decisión
- **Vista (`VisionSensor`, RefCounted por NPC)**: cada 0.2 s (0.45 s si no hay candidatos a <40 m), para cada candidato
  hostil (jugador y NPC de grupos `player`/`npc`) calcula una *ganancia* (`PerceptionConfig.sight_gain`: distancia, ángulo
  en cono 110° o periferia 180°, altura aparente por postura, velocidad, luz, alerta, experiencia) y comprueba línea de
  visión con 2 rayos (cabeza y pecho) contra la capa 1. El nivel de detección sube con el tiempo visible y baja fuera de
  vista. ≥0.35 → estímulo SIGHT con certeza <0.55 (investigar); 1.0 → certeza 1 (combate) y aviso por radio a aliados.
  Enumerar candidatos por grupo no da conocimiento: sólo el rayo y la ganancia deciden.
- **Cadáveres aliados** a ≤40 m en el cono generan una pista sin autor (investigar).
- **Oído (`NoiseEvents`, funciones estáticas)**: quien hace ruido llama a `NoiseEvents.footstep/gunshot/bullet` con su
  nodo; se entrega a los NPC del mismo árbol. Cada NPC calcula el alcance con su `PerceptionConfig` (pasos: sonoridad ×
  30 m; disparos: 250 m; un muro entre medias lo reduce a la mitad con 1 rayo) y estima la posición con error. Los ruidos
  de aliados se ignoran (simplificación). No es un bus global ni un autoload: es una llamada directa con alcance de
  escena (ADR-0004 sigue vigente).
- **Balas cercanas**: `NoiseEvents.bullet` suprime (estrés) a los NPC a ≤2 m de la trayectoria y les da una idea de dónde
  viene el disparo.
- **Memoria**: una pista vaga reciente (un paso) no sobrescribe la posición de un avistamiento de hace <1 s.
- **Navegación**: `NavigationAgent3D` en cada NPC. Si el mapa tiene una `NavigationRegion3D` con malla, se sigue el
  camino; si no (escenarios de prueba), locomoción directa como en M3. La malla del campo de pruebas se **hornea en el
  generador** (`tools/generate_test_range.gd`, a partir de las formas de colisión registradas al construir el mapa) y se
  guarda en la escena: carga instantánea y cambios visibles en los diffs. Las puertas cerradas cuentan como obstáculo.
- **Disparar o moverse**: Atacar sólo puntúa si hay línea de tiro libre de pie hacia la amenaza (o si le están
  disparando); si no, Investigar lleva al NPC a la posición conocida.

## Consecuencias
- Coste: ≤2 rayos por candidato visible cada 0.2 s + 1 rayo por sonido oído. Medición real en la GTX 1650 pendiente.
- Los NPC no abren puertas: el interior del edificio no es navegable para ellos (deuda, M7+).
- Sin luz/noche ni vegetación: `light_level` = 1 fijo hasta el sistema de clima/día (M9).
