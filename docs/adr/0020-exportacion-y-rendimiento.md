# ADR-0020: Exportación Linux, distancias por preset e interpolación de física (M12)

- Estado: Aceptado (2026-12-02).

## Contexto
M12 pide un build distribuible para Linux y optimización. El desarrollo se hace en un contenedor sin GPU: cualquier
cifra de FPS de allí no vale para la GTX 1650 del usuario. El valle (400×400 m) es el mapa más caro: vegetación con
MultiMesh, 12–20 NPC y civiles.

## Decisión
- **Exportación**: `export_presets.cfg` con un preset "Linux" (x86_64, PCK aparte, sin `tests/`, `tools/`, `docs/` ni
  `build/`). `tools/export_linux.sh` exporta a `build/linux/` (ignorado por git) y hace una prueba de humo: lanza el
  binario exportado con `--benchmark` corto en los dos mapas y exige `BENCHMARK_RESULT`. Las plantillas oficiales de
  4.5.1 se descargan de la release de GitHub y se comprueban con `SHA512-SUMS.txt`. No hay exportación en la CI: las
  plantillas pesan ~1 GB por ejecución; se puede añadir con caché si hace falta.
- **Distancias por preset** (`GameSettings`): `view_distance` 450/650/900/1200 m (plano lejano de la cámara) y
  `vegetation_distance` 90/140/220/350 m. `EnvironmentQuality` aplica `visibility_range_end` a los grupos
  `vegetation_small` (×1) y `vegetation` (×2, árboles) con fundido.
- **Vegetación por celdas**: el generador del valle trocea cada MultiMesh en celdas de 64 m. Así el recorte por
  frustum y por distancia funciona por celda y no por capa entera del mapa.
- **Interpolación de física** opcional (`physics_interpolation`, desactivada por defecto, guardada en ajustes): suaviza
  monitores de más de 60 Hz con la física a 60 Hz. Desactivada por defecto hasta probarla en la máquina objetivo.
- **IA**: medido en el contenedor (20 NPC en el valle, headless), el script de los NPC cuesta ~0.7 ms por fotograma
  (locomoción 0.46, el resto <0.1 cada parte). No se añade nivel de detalle de IA: no hay medida en la máquina
  objetivo que lo justifique.

## Consecuencias
- El build se obtiene con un comando y se comprueba que arranca y carga ambos mapas (sin GPU real).
- El rendimiento real sigue sin medir: `tools/benchmark.sh` y `MAP=valley tools/benchmark.sh` en la GTX 1650 deciden
  ADR-0002 y si hace falta LOD de IA o de sombras.
