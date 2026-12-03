# Procedencia y licencias de assets

Registrar **cada** recurso externo antes del commit. Recursos propios también se listan para dejar constancia.

| Archivo | Tipo | Origen | Autor | Licencia | URL | Notas |
|---|---|---|---|---|---|---|
| `assets/materials/prototype_grid.gdshader` | Shader | Propio | Proyecto OBH | Misma que el proyecto | — | Material greybox con cuadrícula métrica |
| `assets/audio/sfx/*.wav` (salvo los de la tabla CC0) | Efectos de sonido | Propio, sintetizado por `tools/generate_sfx.py` (semillas fijas) | Proyecto OBH | Misma que el proyecto | — | Recarga, cerrojo, selector, impactos, puerta, recogida, vendaje y radio. Los disparos, pasos y ambientes pasaron a grabaciones CC0 (M11b) |
| `assets/textures/*.png` | Texturas (albedo + normal, 512 px, repetibles) | Propio, generado por `tools/generate_textures.py` (semilla fija) | Proyecto OBH | Misma que el proyecto | — | Hoy sólo las hojas (`leaves_*`); el resto se sustituyó por texturas CC0 (M11b) |
| `default_bus_layout.tres` | Buses de audio (reverberación) | Propio | Proyecto OBH | Misma que el proyecto | — | SFX, Interior, Ambient (M11) |
| `resources/weapons/*.tres` | Datos de armas | Propio | Proyecto OBH | Misma que el proyecto | — | Armas y calibres (K5, K7) ficticios |
| `assets/effects/muzzle_flash.svg` | Fogonazo | Propio | Proyecto OBH | Misma que el proyecto | — | Destello compartido por armas de jugador y NPC |
| `assets/textures/weapons/*.png` | Texturas de armas (metal, polímero, goma: color, rugosidad, normal; repetibles) | Propio, generado por `tools/generate_weapon_textures.py` (semilla fija) | Proyecto OBH | Misma que el proyecto | — | Se proyectan en triplanar sobre los modelos de armas |
| `assets/effects/*.png` | Texturas de efectos: salpicaduras y charco de sangre, herida, agujero de bala (+ normal), polvo, gota, chispa y esquirla | Propio, generado por `tools/generate_fx_textures.py` (semilla fija) | Proyecto OBH | Misma que el proyecto | — | Calcomanías e impactos de la zona de prueba visual |
| `icon.svg` | Icono | Propio | Proyecto OBH | Misma que el proyecto | — | Provisional |
| Geometría de `scenes/maps/test_range.tscn` y `scenes/maps/valley.tscn` | Mallas primitivas | Generada por `tools/generate_test_range.gd` y `tools/generate_valley.gd` | Proyecto OBH | Misma que el proyecto | — | BoxMesh/PrismMesh/Cylinder/Sphere de Godot |

## Recursos externos CC0 (M11b)

Todos con licencia **CC0 1.0** (dominio público, https://creativecommons.org/publicdomain/zero/1.0/): no exigen atribución, pero se deja constancia. Los originales no se guardan en el repositorio; `tools/prepare_cc0_assets.py` documenta cómo se recortan, se pasan a mono y se igualan de nivel, y permite repetirlo. Comprobado en la página de cada recurso el 2026-12-03; además se revisó el contenido de cada archivo descargado en busca de avisos de licencia distintos (un pack de disparos etiquetado CC0 en OpenGameArt, «Gunshot Sounds» de tabasco, se **descartó** porque su ZIP incluye un aviso CC-BY 3.0 de otro autor).

| Archivo | Tipo | Origen | Autor | Licencia | URL | Notas |
|---|---|---|---|---|---|---|
| `assets/textures/cc0/ground_*.jpg` | Textura PBR 1K (color, normal GL, rugosidad) | ambientCG, «Ground 037» | Lennart Demes (ambientCG) | CC0 1.0 | https://ambientcg.com/view?id=Ground037 | Hierba y tierra; suelo del valle |
| `assets/textures/cc0/plaster_*.jpg` | Textura PBR 1K | ambientCG, «Plaster 007» | Lennart Demes (ambientCG) | CC0 1.0 | https://ambientcg.com/view?id=Plaster007 | Enlucido envejecido; paredes de casas |
| `assets/textures/cc0/stone_*.jpg` | Textura PBR 1K | ambientCG, «Rock 030» | Lennart Demes (ambientCG) | CC0 1.0 | https://ambientcg.com/view?id=Rock030 | Taludes, rocas, muretes, pozo |
| `assets/textures/cc0/concrete_*.jpg` | Textura PBR 1K | ambientCG, «Concrete 034» | Lennart Demes (ambientCG) | CC0 1.0 | https://ambientcg.com/view?id=Concrete034 | Hormigón y caminos (tintado) |
| `assets/textures/cc0/wood_*.jpg` | Textura PBR 1K | ambientCG, «Planks 023 A» | Lennart Demes (ambientCG) | CC0 1.0 | https://ambientcg.com/view?id=Planks023A | Madera y tejados (tintado) |
| `assets/textures/cc0/bark_*.jpg` | Textura PBR 1K | ambientCG, «Bark 014» | Lennart Demes (ambientCG) | CC0 1.0 | https://ambientcg.com/view?id=Bark014 | Troncos |
| `assets/audio/sfx/shot_rifle.wav` | Disparo (fusil K7) | The Free Firearm Sound Library, «Prepared», `AR-15/D_32P.wav` (primer disparo, cerca) | Free Firearm Sound Library team, vía OpenGameArt (subido por bart) | CC0 1.0 | https://opengameart.org/content/the-free-firearm-sound-library | El equipo declara «CC0 NO RIGHTS RESERVED» |
| `assets/audio/sfx/shot_carbine.wav` | Disparo (carabina CX11) | Ídem, `SKS/U_14P.wav` | Ídem | CC0 1.0 | Ídem | |
| `assets/audio/sfx/shot_dmr.wav` | Disparo (DMR30) | Ídem, `Tikka/W_29P.wav` (cerrojo, .30-06) | Ídem | CC0 1.0 | Ídem | Incluye el eco natural del campo de tiro |
| `assets/audio/sfx/shot_distant.wav` | Disparo lejano | Ídem, `AK-47/C_31P.wav` (distancia media), filtro paso bajo 1,8 kHz | Ídem | CC0 1.0 | Ídem | |
| `assets/audio/sfx/footstep_[0-3].wav` | Pasos en tierra/arena | «Fantozzi's Footsteps (Grass/Sand & Stone)», `Fantozzi-Sand{L1,R1,L2,R2}.ogg` | Fantozzi (Freesound), recortado y subido por qubodup | CC0 1.0 | https://opengameart.org/content/fantozzis-footsteps-grasssand-stone | Original: https://freesound.org/people/Fantozzi/packs/10338/ |
| `assets/audio/sfx/amb_wind.wav` | Ambiente en bucle: viento | «Park ambiences», `park_ambience_wind.wav` (tramo 60–80 s, fundido de bucle) | thimras | CC0 1.0 | https://opengameart.org/content/park-ambiences | |
| `assets/audio/sfx/amb_birds.wav` | Ambiente en bucle: pájaros | «Ambient Bird Sounds», `birds-isaiah658_0.ogg` | isaiah658 | CC0 1.0 | https://opengameart.org/content/ambient-bird-sounds | |
| `assets/audio/sfx/amb_crickets.wav` | Ambiente en bucle: grillos | «Crickets Ambient Noise - loopable», `crickets_1.mp3` | wolfgang | CC0 1.0 | https://opengameart.org/content/crickets-ambient-noise-loopable | |
| `assets/audio/sfx/amb_rain.wav` | Ambiente en bucle: lluvia | «Rain (loopable)», `Rain OGG.zip` → `1.ogg` | ylmir | CC0 1.0 | https://opengameart.org/content/rain-loopable | |

## Reconstrucción visual (rama `overhaul/visual-quality`, 2026-12-03)

Todo **CC0 1.0** salvo lo indicado. Los originales no se guardan en el repositorio: se descargan con
`/mnt/project-files/overhaul/fetch_ph.py` y `fetch_ph_alpha.py` (API de Poly Haven, metadatos en `ph_info.json`) y se
procesan con los scripts de `tools/art/` (Blender como módulo de Python, `pip install bpy`). Cada fila de Poly Haven
se genera con `python3 tools/art/ph_license_rows.py <carpeta_poly_haven>` a partir de los autores que publica la API.
Se revisó la licencia de cada fuente el 2026-12-03 (Poly Haven: todo su catálogo es CC0; Quaternius: CC0 declarado en
el paquete y en los repositorios espejo).

### Propios (generados por scripts del proyecto)
| Archivo | Tipo | Origen | Autor | Licencia | URL | Notas |
|---|---|---|---|---|---|---|
| `assets/weapons/*` | Armas ficticias (AR-K7, CX-11, DMR-30) en GLB, con cargador aparte | Propio, `tools/art/build_weapons.py` | Proyecto OBH | Misma que el proyecto | — | Geometría de superficie dura modelada por código; sin copiar armas reales concretas |
| `assets/models/buildings/*.gltf`, `assets/models/buildings/*.bin` | Casas (A: tejado de teja; B: azotea con pretil y toldo), murete de piedra, pozo | Propio, `tools/art/build_houses.py` | Proyecto OBH | Misma que el proyecto | — | Mismas medidas y huecos que los colisionadores de `generate_valley.gd`; texturas Poly Haven (abajo) |
| `assets/terrain/slice/*` | Datos de Terrain3D (alturas, control, color, instancias de hierba) | Propio, `tools/generate_slice.gd` (semillas fijas) | Proyecto OBH | Misma que el proyecto | — | Zona de prueba visual |

### Personajes (Quaternius, CC0, modificados)
| Archivo | Tipo | Origen | Autor | Licencia | URL | Notas |
|---|---|---|---|---|---|---|
| `assets/characters/*.glb` | Soldados Horizon y Dorrak, civil y brazos en primera persona (riggeados, con animaciones) | «Universal Base Characters» (cuerpo masculino, pelo, cejas) vía el espejo `Touhid-HZ/shooter-asset-library`; animaciones de «Universal Animation Library» (versión gratuita) vía el espejo `J-Ponzo/gltf-universal-animation-library` | Quaternius | CC0 1.0 | https://quaternius.com · https://github.com/Touhid-HZ/shooter-asset-library · https://github.com/J-Ponzo/gltf-universal-animation-library | `tools/art/build_characters.py`: animaciones reasignadas al esqueleto (retarget), poses de fusil horneadas con IK, uniformes, chalecos, cascos y gorras generados (propios), armas propias atadas a un hueso. Textura de tejido de Poly Haven «Rough Linen» |
| `assets/characters/*.png` | Texturas extraídas por Godot al importar los GLB anteriores | Ídem | Quaternius (cuerpo, pelo, ojos) y Proyecto OBH (camuflajes, uniformes) | CC0 1.0 / Misma que el proyecto | Ídem | Las genera el importador de Godot; se guardan para que la importación sea estable |
| (dentro de los GLB) tejido | Textura PBR | Poly Haven, «Rough Linen» | colormass, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/rough_linen | Relieve y rugosidad de los uniformes |

### Poly Haven (modelos, texturas y cielo)
| Archivo | Tipo | Origen | Autor | Licencia | URL | Notas |
|---|---|---|---|---|---|---|
| `assets/models/vegetation/dandelion_01/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Dandelion 01» | Rob Tuytel, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/dandelion_01 | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/dandelion_01/textures/*` | Texturas del anterior | Poly Haven, «Dandelion 01» | Rob Tuytel, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/dandelion_01 | Ídem |
| `assets/models/vegetation/dead_tree_trunk_02/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Dead Tree Trunk 02» | Jenelle van Heerden, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/dead_tree_trunk_02 | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/dead_tree_trunk_02/textures/*` | Texturas del anterior | Poly Haven, «Dead Tree Trunk 02» | Jenelle van Heerden, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/dead_tree_trunk_02 | Ídem |
| `assets/models/vegetation/dry_branches_medium_01/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Dry Branches Medium 01» | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/dry_branches_medium_01 | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/dry_branches_medium_01/textures/*` | Texturas del anterior | Poly Haven, «Dry Branches Medium 01» | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/dry_branches_medium_01 | Ídem |
| `assets/models/vegetation/grass_bermuda_01/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Grass Bermuda 01» | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/grass_bermuda_01 | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/grass_bermuda_01/textures/*` | Texturas del anterior | Poly Haven, «Grass Bermuda 01» | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/grass_bermuda_01 | Ídem |
| `assets/models/vegetation/grass_medium_01/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Grass Medium 01» | Rob Tuytel, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/grass_medium_01 | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/grass_medium_01/textures/*` | Texturas del anterior | Poly Haven, «Grass Medium 01» | Rob Tuytel, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/grass_medium_01 | Ídem |
| `assets/models/vegetation/island_tree_02/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Island Tree 02» | Rob Tuytel, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/island_tree_02 | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/island_tree_02/textures/*` | Texturas del anterior | Poly Haven, «Island Tree 02» | Rob Tuytel, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/island_tree_02 | Ídem |
| `assets/models/vegetation/nettle_plant/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Nettle Plant» | Rob Tuytel, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/nettle_plant | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/nettle_plant/textures/*` | Texturas del anterior | Poly Haven, «Nettle Plant» | Rob Tuytel, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/nettle_plant | Ídem |
| `assets/models/vegetation/searsia_burchellii/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Searsia Burchellii» | James Ray Cock, Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/searsia_burchellii | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/searsia_burchellii/textures/*` | Texturas del anterior | Poly Haven, «Searsia Burchellii» | James Ray Cock, Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/searsia_burchellii | Ídem |
| `assets/models/vegetation/searsia_lucida/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Searsia Lucida» | James Ray Cock, Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/searsia_lucida | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/searsia_lucida/textures/*` | Texturas del anterior | Poly Haven, «Searsia Lucida» | James Ray Cock, Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/searsia_lucida | Ídem |
| `assets/models/vegetation/shrub_01/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Shrub 01» | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/shrub_01 | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/shrub_01/textures/*` | Texturas del anterior | Poly Haven, «Shrub 01» | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/shrub_01 | Ídem |
| `assets/models/vegetation/shrub_02/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Shrub 02» | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/shrub_02 | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/shrub_02/textures/*` | Texturas del anterior | Poly Haven, «Shrub 02» | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/shrub_02 | Ídem |
| `assets/models/vegetation/shrub_03/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Shrub 03» | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/shrub_03 | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/shrub_03/textures/*` | Texturas del anterior | Poly Haven, «Shrub 03» | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/shrub_03 | Ídem |
| `assets/models/vegetation/shrub_04/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Shrub 04» | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/shrub_04 | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/shrub_04/textures/*` | Texturas del anterior | Poly Haven, «Shrub 04» | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/shrub_04 | Ídem |
| `assets/models/vegetation/weed_plant_02/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Weed Plant 02» | Rob Tuytel, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/weed_plant_02 | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/weed_plant_02/textures/*` | Texturas del anterior | Poly Haven, «Weed Plant 02» | Rob Tuytel, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/weed_plant_02 | Ídem |
| `assets/models/vegetation/wild_rooibos_bush/*` | Vegetación (modelo 3D + texturas PBR) | Poly Haven, «Wild Rooibos Bush» | James Ray Cock, Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/wild_rooibos_bush | Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado en el difuso, alpha-test (`tools/art/prepare_ph.py`) |
| `assets/models/vegetation/wild_rooibos_bush/textures/*` | Texturas del anterior | Poly Haven, «Wild Rooibos Bush» | James Ray Cock, Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/wild_rooibos_bush | Ídem |
| `assets/models/rocks/namaqualand_boulder_02/*` | Roca (modelo 3D + texturas PBR) | Poly Haven, «Namaqualand Boulder 02» | Greg Zaal, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/namaqualand_boulder_02 | Decimado, texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/rocks/namaqualand_boulder_02/textures/*` | Texturas del anterior | Poly Haven, «Namaqualand Boulder 02» | Greg Zaal, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/namaqualand_boulder_02 | Ídem |
| `assets/models/rocks/namaqualand_boulder_04/*` | Roca (modelo 3D + texturas PBR) | Poly Haven, «Namaqualand Boulder 04» | Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/namaqualand_boulder_04 | Decimado, texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/rocks/namaqualand_boulder_04/textures/*` | Texturas del anterior | Poly Haven, «Namaqualand Boulder 04» | Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/namaqualand_boulder_04 | Ídem |
| `assets/models/rocks/namaqualand_stones_01/*` | Roca (modelo 3D + texturas PBR) | Poly Haven, «Namaqualand Stones 01» | Greg Zaal, Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/namaqualand_stones_01 | Decimado, texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/rocks/namaqualand_stones_01/textures/*` | Texturas del anterior | Poly Haven, «Namaqualand Stones 01» | Greg Zaal, Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/namaqualand_stones_01 | Ídem |
| `assets/models/rocks/rock_07/*` | Roca (modelo 3D + texturas PBR) | Poly Haven, «Rock 07» | Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/rock_07 | Decimado, texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/rocks/rock_07/textures/*` | Texturas del anterior | Poly Haven, «Rock 07» | Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/rock_07 | Ídem |
| `assets/models/rocks/rock_09/*` | Roca (modelo 3D + texturas PBR) | Poly Haven, «Rock 09» | Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/rock_09 | Decimado, texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/rocks/rock_09/textures/*` | Texturas del anterior | Poly Haven, «Rock 09» | Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/rock_09 | Ídem |
| `assets/models/rocks/rock_face_01/*` | Roca (modelo 3D + texturas PBR) | Poly Haven, «Rock Face 01» | Dario Barresi | CC0 1.0 | https://polyhaven.com/a/rock_face_01 | Decimado, texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/rocks/rock_face_01/textures/*` | Texturas del anterior | Poly Haven, «Rock Face 01» | Dario Barresi | CC0 1.0 | https://polyhaven.com/a/rock_face_01 | Ídem |
| `assets/models/rocks/rock_moss_set_02/*` | Roca (modelo 3D + texturas PBR) | Poly Haven, «Rock Moss Set 02» | Kless Gyzen | CC0 1.0 | https://polyhaven.com/a/rock_moss_set_02 | Decimado, texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/rocks/rock_moss_set_02/textures/*` | Texturas del anterior | Poly Haven, «Rock Moss Set 02» | Kless Gyzen | CC0 1.0 | https://polyhaven.com/a/rock_moss_set_02 | Ídem |
| `assets/models/rocks/stone_01/*` | Roca (modelo 3D + texturas PBR) | Poly Haven, «Stone 01» | Dario Barresi, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/stone_01 | Decimado, texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/rocks/stone_01/textures/*` | Texturas del anterior | Poly Haven, «Stone 01» | Dario Barresi, Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/stone_01 | Ídem |
| `assets/models/props/WoodenTable_01/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Wooden Table 01» | Ethan Place | CC0 1.0 | https://polyhaven.com/a/WoodenTable_01 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/WoodenTable_01/textures/*` | Texturas del anterior | Poly Haven, «Wooden Table 01» | Ethan Place | CC0 1.0 | https://polyhaven.com/a/WoodenTable_01 | Ídem |
| `assets/models/props/ammo_box/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Ammo Box» | DanKit | CC0 1.0 | https://polyhaven.com/a/ammo_box | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/ammo_box/textures/*` | Texturas del anterior | Poly Haven, «Ammo Box» | DanKit | CC0 1.0 | https://polyhaven.com/a/ammo_box | Ídem |
| `assets/models/props/barrel_03/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Barrel 03» | Serhii Khromov | CC0 1.0 | https://polyhaven.com/a/barrel_03 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/barrel_03/textures/*` | Texturas del anterior | Poly Haven, «Barrel 03» | Serhii Khromov | CC0 1.0 | https://polyhaven.com/a/barrel_03 | Ídem |
| `assets/models/props/cardboard_box_01/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Cardboard Box 01» | Rahul Chaudhary | CC0 1.0 | https://polyhaven.com/a/cardboard_box_01 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/cardboard_box_01/textures/*` | Texturas del anterior | Poly Haven, «Cardboard Box 01» | Rahul Chaudhary | CC0 1.0 | https://polyhaven.com/a/cardboard_box_01 | Ídem |
| `assets/models/props/ceramic_vase_01/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Ceramic Vase 01» | James Ray Cock | CC0 1.0 | https://polyhaven.com/a/ceramic_vase_01 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/ceramic_vase_01/textures/*` | Texturas del anterior | Poly Haven, «Ceramic Vase 01» | James Ray Cock | CC0 1.0 | https://polyhaven.com/a/ceramic_vase_01 | Ídem |
| `assets/models/props/compost_bag_02/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Compost Bag 02» | Satyaki Mandal | CC0 1.0 | https://polyhaven.com/a/compost_bag_02 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/compost_bag_02/textures/*` | Texturas del anterior | Poly Haven, «Compost Bag 02» | Satyaki Mandal | CC0 1.0 | https://polyhaven.com/a/compost_bag_02 | Ídem |
| `assets/models/props/concrete_road_barrier_02/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Concrete Road Barrier 02» | Amal Kumar | CC0 1.0 | https://polyhaven.com/a/concrete_road_barrier_02 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/concrete_road_barrier_02/textures/*` | Texturas del anterior | Poly Haven, «Concrete Road Barrier 02» | Amal Kumar | CC0 1.0 | https://polyhaven.com/a/concrete_road_barrier_02 | Ídem |
| `assets/models/props/covered_car/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Covered Car» | MP | CC0 1.0 | https://polyhaven.com/a/covered_car | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/covered_car/textures/*` | Texturas del anterior | Poly Haven, «Covered Car» | MP | CC0 1.0 | https://polyhaven.com/a/covered_car | Ídem |
| `assets/models/props/hand_truck/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Hand Truck» | Mutanzom3D | CC0 1.0 | https://polyhaven.com/a/hand_truck | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/hand_truck/textures/*` | Texturas del anterior | Poly Haven, «Hand Truck» | Mutanzom3D | CC0 1.0 | https://polyhaven.com/a/hand_truck | Ídem |
| `assets/models/props/jug_01/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Jug 01» | Kuutti Siitonen | CC0 1.0 | https://polyhaven.com/a/jug_01 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/jug_01/textures/*` | Texturas del anterior | Poly Haven, «Jug 01» | Kuutti Siitonen | CC0 1.0 | https://polyhaven.com/a/jug_01 | Ídem |
| `assets/models/props/medical_box/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Medical Box» | Ulan Cabanilla | CC0 1.0 | https://polyhaven.com/a/medical_box | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/medical_box/textures/*` | Texturas del anterior | Poly Haven, «Medical Box» | Ulan Cabanilla | CC0 1.0 | https://polyhaven.com/a/medical_box | Ídem |
| `assets/models/props/metal_jerrycan_green/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Metal Jerrycan Green» | Ulan Cabanilla | CC0 1.0 | https://polyhaven.com/a/metal_jerrycan_green | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/metal_jerrycan_green/textures/*` | Texturas del anterior | Poly Haven, «Metal Jerrycan Green» | Ulan Cabanilla | CC0 1.0 | https://polyhaven.com/a/metal_jerrycan_green | Ídem |
| `assets/models/props/metal_toolbox/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Metal Toolbox» | Mateusz Sadek | CC0 1.0 | https://polyhaven.com/a/metal_toolbox | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/metal_toolbox/textures/*` | Texturas del anterior | Poly Haven, «Metal Toolbox» | Mateusz Sadek | CC0 1.0 | https://polyhaven.com/a/metal_toolbox | Ídem |
| `assets/models/props/metal_trash_can/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Metal Trash Can» | GurJas Studios | CC0 1.0 | https://polyhaven.com/a/metal_trash_can | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/metal_trash_can/textures/*` | Texturas del anterior | Poly Haven, «Metal Trash Can» | GurJas Studios | CC0 1.0 | https://polyhaven.com/a/metal_trash_can | Ídem |
| `assets/models/props/old_bed_frame/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Old Bed Frame» | Luca B | CC0 1.0 | https://polyhaven.com/a/old_bed_frame | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/old_bed_frame/textures/*` | Texturas del anterior | Poly Haven, «Old Bed Frame» | Luca B | CC0 1.0 | https://polyhaven.com/a/old_bed_frame | Ídem |
| `assets/models/props/old_gas_mask/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Old Gas Mask» | Michał Wiśniewski | CC0 1.0 | https://polyhaven.com/a/old_gas_mask | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/old_gas_mask/textures/*` | Texturas del anterior | Poly Haven, «Old Gas Mask» | Michał Wiśniewski | CC0 1.0 | https://polyhaven.com/a/old_gas_mask | Ídem |
| `assets/models/props/old_military_crate/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Old Military Crate» | Jack Mava | CC0 1.0 | https://polyhaven.com/a/old_military_crate | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/old_military_crate/textures/*` | Texturas del anterior | Poly Haven, «Old Military Crate» | Jack Mava | CC0 1.0 | https://polyhaven.com/a/old_military_crate | Ídem |
| `assets/models/props/old_tyre/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Old Tyre» | MP | CC0 1.0 | https://polyhaven.com/a/old_tyre | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/old_tyre/textures/*` | Texturas del anterior | Poly Haven, «Old Tyre» | MP | CC0 1.0 | https://polyhaven.com/a/old_tyre | Ídem |
| `assets/models/props/painted_wooden_bench/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Painted Wooden Bench» | Kirill Sannikov | CC0 1.0 | https://polyhaven.com/a/painted_wooden_bench | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/painted_wooden_bench/textures/*` | Texturas del anterior | Poly Haven, «Painted Wooden Bench» | Kirill Sannikov | CC0 1.0 | https://polyhaven.com/a/painted_wooden_bench | Ídem |
| `assets/models/props/painted_wooden_cabinet/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Painted Wooden Cabinet» | Kirill Sannikov | CC0 1.0 | https://polyhaven.com/a/painted_wooden_cabinet | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/painted_wooden_cabinet/textures/*` | Texturas del anterior | Poly Haven, «Painted Wooden Cabinet» | Kirill Sannikov | CC0 1.0 | https://polyhaven.com/a/painted_wooden_cabinet | Ídem |
| `assets/models/props/painted_wooden_chair_01/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Painted Wooden Chair 01» | Kuutti Siitonen | CC0 1.0 | https://polyhaven.com/a/painted_wooden_chair_01 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/painted_wooden_chair_01/textures/*` | Texturas del anterior | Poly Haven, «Painted Wooden Chair 01» | Kuutti Siitonen | CC0 1.0 | https://polyhaven.com/a/painted_wooden_chair_01 | Ídem |
| `assets/models/props/painted_wooden_shelves/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Painted Wooden Shelves» | Kirill Sannikov | CC0 1.0 | https://polyhaven.com/a/painted_wooden_shelves | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/painted_wooden_shelves/textures/*` | Texturas del anterior | Poly Haven, «Painted Wooden Shelves» | Kirill Sannikov | CC0 1.0 | https://polyhaven.com/a/painted_wooden_shelves | Ídem |
| `assets/models/props/painted_wooden_stool/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Painted Wooden Stool» | Kirill Sannikov | CC0 1.0 | https://polyhaven.com/a/painted_wooden_stool | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/painted_wooden_stool/textures/*` | Texturas del anterior | Poly Haven, «Painted Wooden Stool» | Kirill Sannikov | CC0 1.0 | https://polyhaven.com/a/painted_wooden_stool | Ídem |
| `assets/models/props/painted_wooden_table/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Painted Wooden Table» | Kirill Sannikov | CC0 1.0 | https://polyhaven.com/a/painted_wooden_table | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/painted_wooden_table/textures/*` | Texturas del anterior | Poly Haven, «Painted Wooden Table» | Kirill Sannikov | CC0 1.0 | https://polyhaven.com/a/painted_wooden_table | Ídem |
| `assets/models/props/planter_pot_clay/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Planter Pot Clay» | Amal Kumar | CC0 1.0 | https://polyhaven.com/a/planter_pot_clay | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/planter_pot_clay/textures/*` | Texturas del anterior | Poly Haven, «Planter Pot Clay» | Amal Kumar | CC0 1.0 | https://polyhaven.com/a/planter_pot_clay | Ídem |
| `assets/models/props/plastic_crate_01/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Plastic Crate 01» | PierreB3D | CC0 1.0 | https://polyhaven.com/a/plastic_crate_01 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/plastic_crate_01/textures/*` | Texturas del anterior | Poly Haven, «Plastic Crate 01» | PierreB3D | CC0 1.0 | https://polyhaven.com/a/plastic_crate_01 | Ídem |
| `assets/models/props/plastic_monobloc_chair_01/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Plastic Monobloc Chair 01» | Kuutti Siitonen | CC0 1.0 | https://polyhaven.com/a/plastic_monobloc_chair_01 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/plastic_monobloc_chair_01/textures/*` | Texturas del anterior | Poly Haven, «Plastic Monobloc Chair 01» | Kuutti Siitonen | CC0 1.0 | https://polyhaven.com/a/plastic_monobloc_chair_01 | Ídem |
| `assets/models/props/portable_generator/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Portable Generator» | James Ray Cock | CC0 1.0 | https://polyhaven.com/a/portable_generator | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/portable_generator/textures/*` | Texturas del anterior | Poly Haven, «Portable Generator» | James Ray Cock | CC0 1.0 | https://polyhaven.com/a/portable_generator | Ídem |
| `assets/models/props/propane_tank/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Propane Tank» | Slinc | CC0 1.0 | https://polyhaven.com/a/propane_tank | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/propane_tank/textures/*` | Texturas del anterior | Poly Haven, «Propane Tank» | Slinc | CC0 1.0 | https://polyhaven.com/a/propane_tank | Ídem |
| `assets/models/props/russian_food_cans_01/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Russian Food Cans 01» | Kosan Aziz | CC0 1.0 | https://polyhaven.com/a/russian_food_cans_01 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/russian_food_cans_01/textures/*` | Texturas del anterior | Poly Haven, «Russian Food Cans 01» | Kosan Aziz | CC0 1.0 | https://polyhaven.com/a/russian_food_cans_01 | Ídem |
| `assets/models/props/rusted_wheel_rim_01/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Rusted Wheel Rim 01» | John Hutcheson | CC0 1.0 | https://polyhaven.com/a/rusted_wheel_rim_01 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/rusted_wheel_rim_01/textures/*` | Texturas del anterior | Poly Haven, «Rusted Wheel Rim 01» | John Hutcheson | CC0 1.0 | https://polyhaven.com/a/rusted_wheel_rim_01 | Ídem |
| `assets/models/props/street_lamp_02/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Street Lamp 02» | Josh Dean | CC0 1.0 | https://polyhaven.com/a/street_lamp_02 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/street_lamp_02/textures/*` | Texturas del anterior | Poly Haven, «Street Lamp 02» | Josh Dean | CC0 1.0 | https://polyhaven.com/a/street_lamp_02 | Ídem |
| `assets/models/props/utility_box_01/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Utility Box 01» | James Ray Cock | CC0 1.0 | https://polyhaven.com/a/utility_box_01 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/utility_box_01/textures/*` | Texturas del anterior | Poly Haven, «Utility Box 01» | James Ray Cock | CC0 1.0 | https://polyhaven.com/a/utility_box_01 | Ídem |
| `assets/models/props/vintage_wooden_drawer_01/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Vintage Wooden Drawer 01» | James Ray Cock | CC0 1.0 | https://polyhaven.com/a/vintage_wooden_drawer_01 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/vintage_wooden_drawer_01/textures/*` | Texturas del anterior | Poly Haven, «Vintage Wooden Drawer 01» | James Ray Cock | CC0 1.0 | https://polyhaven.com/a/vintage_wooden_drawer_01 | Ídem |
| `assets/models/props/wicker_basket_01/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Wicker Basket 01» | Kuutti Siitonen | CC0 1.0 | https://polyhaven.com/a/wicker_basket_01 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/wicker_basket_01/textures/*` | Texturas del anterior | Poly Haven, «Wicker Basket 01» | Kuutti Siitonen | CC0 1.0 | https://polyhaven.com/a/wicker_basket_01 | Ídem |
| `assets/models/props/wooden_bookshelf_worn/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Wooden Bookshelf Worn» | Ulan Cabanilla | CC0 1.0 | https://polyhaven.com/a/wooden_bookshelf_worn | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/wooden_bookshelf_worn/textures/*` | Texturas del anterior | Poly Haven, «Wooden Bookshelf Worn» | Ulan Cabanilla | CC0 1.0 | https://polyhaven.com/a/wooden_bookshelf_worn | Ídem |
| `assets/models/props/wooden_bucket_02/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Wooden Bucket 02» | James Ray Cock | CC0 1.0 | https://polyhaven.com/a/wooden_bucket_02 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/wooden_bucket_02/textures/*` | Texturas del anterior | Poly Haven, «Wooden Bucket 02» | James Ray Cock | CC0 1.0 | https://polyhaven.com/a/wooden_bucket_02 | Ídem |
| `assets/models/props/wooden_crate_01/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Wooden Crate 01» | James Ray Cock | CC0 1.0 | https://polyhaven.com/a/wooden_crate_01 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/wooden_crate_01/textures/*` | Texturas del anterior | Poly Haven, «Wooden Crate 01» | James Ray Cock | CC0 1.0 | https://polyhaven.com/a/wooden_crate_01 | Ídem |
| `assets/models/props/wooden_crate_02/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Wooden Crate 02» | James Ray Cock, Jurita Burger | CC0 1.0 | https://polyhaven.com/a/wooden_crate_02 | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/wooden_crate_02/textures/*` | Texturas del anterior | Poly Haven, «Wooden Crate 02» | James Ray Cock, Jurita Burger | CC0 1.0 | https://polyhaven.com/a/wooden_crate_02 | Ídem |
| `assets/models/props/wooden_ladder/*` | Objeto (modelo 3D + texturas PBR) | Poly Haven, «Wooden Ladder» | Miroslav Turura | CC0 1.0 | https://polyhaven.com/a/wooden_ladder | Texturas a 1K (`tools/art/prepare_ph.py`) |
| `assets/models/props/wooden_ladder/textures/*` | Texturas del anterior | Poly Haven, «Wooden Ladder» | Miroslav Turura | CC0 1.0 | https://polyhaven.com/a/wooden_ladder | Ídem |
| `assets/models/buildings/textures/brick_villa_floor_*` | Textura PBR (1K) | Poly Haven, «Brick Villa Floor» | Dimitrios Savva | CC0 1.0 | https://polyhaven.com/a/brick_villa_floor | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/damaged_plaster_*` | Textura PBR (1K) | Poly Haven, «Damaged Plaster» | Amal Kumar | CC0 1.0 | https://polyhaven.com/a/damaged_plaster | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/old_planks_02_*` | Textura PBR (1K) | Poly Haven, «Old Planks 02» | Rob Tuytel | CC0 1.0 | https://polyhaven.com/a/old_planks_02 | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/old_wooden_floor_01_*` | Textura PBR (1K) | Poly Haven, «Old Wooden Floor 01» | Charlotte Baglioni, Dario Barresi | CC0 1.0 | https://polyhaven.com/a/old_wooden_floor_01 | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/plaster_stone_wall_01_*` | Textura PBR (1K) | Poly Haven, «Plaster Stone Wall 01» | Charlotte Baglioni | CC0 1.0 | https://polyhaven.com/a/plaster_stone_wall_01 | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/plastered_wall_02_*` | Textura PBR (1K) | Poly Haven, «Plastered Wall 02» | Charlotte Baglioni | CC0 1.0 | https://polyhaven.com/a/plastered_wall_02 | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/roof_planks_*` | Textura PBR (1K) | Poly Haven, «Roof Planks» | Rob Tuytel | CC0 1.0 | https://polyhaven.com/a/roof_planks | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/roof_tiles_*` | Textura PBR (1K) | Poly Haven, «Roof Tiles» | Stephan Seeliger | CC0 1.0 | https://polyhaven.com/a/roof_tiles | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/rough_concrete_*` | Textura PBR (1K) | Poly Haven, «Rough Concrete» | Dimitrios Savva | CC0 1.0 | https://polyhaven.com/a/rough_concrete | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/rough_pine_door_*` | Textura PBR (1K) | Poly Haven, «Rough Pine Door» | Dimitrios Savva | CC0 1.0 | https://polyhaven.com/a/rough_pine_door | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/rustic_stone_wall_*` | Textura PBR (1K) | Poly Haven, «Rustic Stone Wall» | Dimitrios Savva | CC0 1.0 | https://polyhaven.com/a/rustic_stone_wall | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/rusty_corrugated_iron_*` | Textura PBR (1K) | Poly Haven, «Rusty Corrugated Iron» | Charlotte Baglioni | CC0 1.0 | https://polyhaven.com/a/rusty_corrugated_iron | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/rusty_metal_02_*` | Textura PBR (1K) | Poly Haven, «Rusty Metal 02» | Rob Tuytel | CC0 1.0 | https://polyhaven.com/a/rusty_metal_02 | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/weathered_planks_*` | Textura PBR (1K) | Poly Haven, «Weathered Planks» | Dario Barresi, Dimitrios Savva | CC0 1.0 | https://polyhaven.com/a/weathered_planks | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/wood_peeling_paint_weathered_*` | Textura PBR (1K) | Poly Haven, «Wood Peeling Paint Weathered» | Rob Tuytel, Dimitrios Savva | CC0 1.0 | https://polyhaven.com/a/wood_peeling_paint_weathered | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/models/buildings/textures/worn_plaster_wall_*` | Textura PBR (1K) | Poly Haven, «Worn Plaster Wall» | Dimitrios Savva | CC0 1.0 | https://polyhaven.com/a/worn_plaster_wall | Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`) |
| `assets/terrain/brown_mud_dry_*` | Textura de terreno (albedo+altura, normal+rugosidad, 1K) | Poly Haven, «Brown Mud Dry» | Rob Tuytel | CC0 1.0 | https://polyhaven.com/a/brown_mud_dry | Reempaquetada para Terrain3D |
| `assets/terrain/dry_ground_rocks_*` | Textura de terreno (albedo+altura, normal+rugosidad, 1K) | Poly Haven, «Dry Ground Rocks» | Rob Tuytel | CC0 1.0 | https://polyhaven.com/a/dry_ground_rocks | Reempaquetada para Terrain3D |
| `assets/terrain/rock_face_*` | Textura de terreno (albedo+altura, normal+rugosidad, 1K) | Poly Haven, «Rock Face» | Greg Zaal, Dario Barresi | CC0 1.0 | https://polyhaven.com/a/rock_face | Reempaquetada para Terrain3D |
| `assets/terrain/rocky_trail_*` | Textura de terreno (albedo+altura, normal+rugosidad, 1K) | Poly Haven, «Rocky Trail» | Amal Kumar | CC0 1.0 | https://polyhaven.com/a/rocky_trail | Reempaquetada para Terrain3D |
| `assets/terrain/sparse_grass_*` | Textura de terreno (albedo+altura, normal+rugosidad, 1K) | Poly Haven, «Sparse Grass» | Amal Kumar | CC0 1.0 | https://polyhaven.com/a/sparse_grass | Reempaquetada para Terrain3D |
| `assets/terrain/withered_grass_*` | Textura de terreno (albedo+altura, normal+rugosidad, 1K) | Poly Haven, «Withered Grass» | Charlotte Baglioni | CC0 1.0 | https://polyhaven.com/a/withered_grass | Reempaquetada para Terrain3D |
| `assets/sky/kloofendal_43d_clear_puresky_2k.exr` | Cielo HDRI | Poly Haven, «Kloofendal 43d Clear (Pure Sky)» | Greg Zaal | CC0 1.0 | https://polyhaven.com/a/kloofendal_43d_clear_puresky | Reducido a 2K y con el sol recortado a 16 (el sol lo pone la DirectionalLight3D) |

## Software de terceros
| Componente | Licencia | Uso |
|---|---|---|
| Godot Engine 4.5.1 | MIT | Motor |
| Jolt Physics (integrado en Godot) | MIT | Física |
| Terrain3D 1.1.0 (TokisanGames), en `addons/terrain_3d/` | MIT (`addons/terrain_3d/LICENSE.txt`) | Terreno por regiones, colisión e instanciador de hierba. Compilado desde el código fuente (sólo Linux x86_64) con un parche propio que acota los índices de los arrays del shader (`addons/terrain_3d/obh_shader_bounds.patch`): sin él, el renderizado por software (lavapipe) se cuelga |
| Fuente por defecto del tema de Godot (incluida en el motor) | Licencias de Godot (ver `godot --license` / COPYRIGHT.txt) | UI |

> Pendiente de decisión del propietario: licencia del propio proyecto (no hay LICENSE todavía).
