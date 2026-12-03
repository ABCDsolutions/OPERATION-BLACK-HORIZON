# Procedencia y licencias de assets

Registrar **cada** recurso externo antes del commit. Recursos propios también se listan para dejar constancia.

| Archivo | Tipo | Origen | Autor | Licencia | URL | Notas |
|---|---|---|---|---|---|---|
| `assets/materials/prototype_grid.gdshader` | Shader | Propio | Proyecto OBH | Misma que el proyecto | — | Material greybox con cuadrícula métrica |
| `assets/audio/sfx/*.wav` (salvo los de la tabla CC0) | Efectos de sonido | Propio, sintetizado por `tools/generate_sfx.py` (semillas fijas) | Proyecto OBH | Misma que el proyecto | — | Recarga, cerrojo, selector, impactos, puerta, recogida, vendaje y radio. Los disparos, pasos y ambientes pasaron a grabaciones CC0 (M11b) |
| `assets/textures/*.png` | Texturas (albedo + normal, 512 px, repetibles) | Propio, generado por `tools/generate_textures.py` (semilla fija) | Proyecto OBH | Misma que el proyecto | — | Hoy sólo las hojas (`leaves_*`); el resto se sustituyó por texturas CC0 (M11b) |
| `default_bus_layout.tres` | Buses de audio (reverberación) | Propio | Proyecto OBH | Misma que el proyecto | — | SFX, Interior, Ambient (M11) |
| `resources/weapons/*.tres` | Datos de armas | Propio | Proyecto OBH | Misma que el proyecto | — | Armas y calibres (K5, K7) ficticios |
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

## Software de terceros
| Componente | Licencia | Uso |
|---|---|---|
| Godot Engine 4.5.1 | MIT | Motor |
| Jolt Physics (integrado en Godot) | MIT | Física |
| Fuente por defecto del tema de Godot (incluida en el motor) | Licencias de Godot (ver `godot --license` / COPYRIGHT.txt) | UI |

> Pendiente de decisión del propietario: licencia del propio proyecto (no hay LICENSE todavía).
