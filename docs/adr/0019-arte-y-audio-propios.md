# ADR-0019: Texturas y audio propios generados, audio espacial (M11)

- Estado: Aceptado (2026-12-02).

## Contexto
M11 pide dirección artística y sonido. La dirección de arte permite librerías CC0 (Poly Haven, ambientCG, Kenney), pero
el entorno de desarrollo en la nube no tiene acceso a esos dominios (la política de red los bloquea). Tampoco se puede
escuchar audio en el contenedor. Prioridad del proyecto: jugabilidad e IA antes que calidad visual.

## Decisión
- **Texturas propias** generadas por `tools/generate_textures.py` (numpy + Pillow, semilla fija): suelo, enlucido,
  piedra, hormigón, madera, corteza y hojas; albedo + normal 512 px, repetibles (ruido en el dominio de frecuencias y
  Voronoi toroidal). Importadas con compresión VRAM, mipmaps y mapa de normales.
- **Materiales triplanares en espacio mundo** (`MapBuilder._tex_mat`): densidad de texel constante en cajas de
  cualquier tamaño sin UV. El valle usa texturas; el campo de pruebas mantiene la cuadrícula métrica (sirve para medir).
- **Audio**: `generate_sfx.py` añade ambientes en bucle (viento, pájaros, grillos, lluvia), disparo lejano y radio, con
  un generador aleatorio aparte para no cambiar los sonidos existentes. Buses `SFX` (reverberación exterior ligera),
  `Interior` (sala) y `Ambient` en `default_bus_layout.tres`.
- **`SpatialAudio`**: los disparos de NPC a más de 120 m usan la muestra lejana; con un muro entre fuente y oyente bajan
  8 dB y se filtran a 1.2 kHz. Cada casa generada tiene un `Area3D` que envía a `Interior`. El ambiente depende de
  `Conditions` (pájaros de día, grillos de noche, lluvia).
- **Siluetas**: los soldados llevan casco, chaleco y mochila (sólo visual); los civiles no.
- **Carga**: `NpcAgent` ya no precarga `default_movement.tres` (un `preload` dentro de un ciclo de dependencias lo
  entregaba sin script); se carga en `_ready`.

## Consecuencias
- Cero dependencias de licencia externa por ahora; `test_every_asset_is_registered` falla si un archivo de `assets/` no
  está en `docs/ASSET_LICENSES.md`.
- Sustituir por grabaciones/texturas CC0 reales sigue abierto: requiere permitir esos dominios en la red del entorno o
  hacerlo en la máquina del usuario, registrando cada archivo antes del commit.
- Nada de esto se ha escuchado: el audio queda en la lista de pruebas manuales.
