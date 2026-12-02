# Procedencia y licencias de assets

Registrar **cada** recurso externo antes del commit. Recursos propios también se listan para dejar constancia.

| Archivo | Tipo | Origen | Autor | Licencia | URL | Notas |
|---|---|---|---|---|---|---|
| `assets/materials/prototype_grid.gdshader` | Shader | Propio | Proyecto OBH | Misma que el proyecto | — | Material greybox con cuadrícula métrica |
| `assets/audio/sfx/*.wav` | Efectos de sonido y ambientes en bucle | Propio, sintetizado por `tools/generate_sfx.py` (semillas fijas) | Proyecto OBH | Misma que el proyecto | — | Incluye viento, pájaros, grillos, lluvia, disparo lejano y radio (M11). Sin grabaciones externas todavía |
| `assets/textures/*.png` | Texturas (albedo + normal, 512 px, repetibles) | Propio, generado por `tools/generate_textures.py` (semilla fija) | Proyecto OBH | Misma que el proyecto | — | Suelo, enlucido, piedra, hormigón, madera, corteza, hojas (M11) |
| `default_bus_layout.tres` | Buses de audio (reverberación) | Propio | Proyecto OBH | Misma que el proyecto | — | SFX, Interior, Ambient (M11) |
| `resources/weapons/*.tres` | Datos de armas | Propio | Proyecto OBH | Misma que el proyecto | — | Armas y calibres (K5, K7) ficticios |
| `icon.svg` | Icono | Propio | Proyecto OBH | Misma que el proyecto | — | Provisional |
| Geometría de `scenes/maps/test_range.tscn` y `scenes/maps/valley.tscn` | Mallas primitivas | Generada por `tools/generate_test_range.gd` y `tools/generate_valley.gd` | Proyecto OBH | Misma que el proyecto | — | BoxMesh/PrismMesh/Cylinder/Sphere de Godot |

## Software de terceros
| Componente | Licencia | Uso |
|---|---|---|
| Godot Engine 4.5.1 | MIT | Motor |
| Jolt Physics (integrado en Godot) | MIT | Física |
| Fuente por defecto del tema de Godot (incluida en el motor) | Licencias de Godot (ver `godot --license` / COPYRIGHT.txt) | UI |

> Pendiente de decisión del propietario: licencia del propio proyecto (no hay LICENSE todavía).
