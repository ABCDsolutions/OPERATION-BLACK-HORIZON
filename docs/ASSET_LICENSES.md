# Procedencia y licencias de assets

Registrar **cada** recurso externo antes del commit. Recursos propios también se listan para dejar constancia.

| Archivo | Tipo | Origen | Autor | Licencia | URL | Notas |
|---|---|---|---|---|---|---|
| `assets/materials/prototype_grid.gdshader` | Shader | Propio | Proyecto OBH | Misma que el proyecto | — | Material greybox con cuadrícula métrica |
| `icon.svg` | Icono | Propio | Proyecto OBH | Misma que el proyecto | — | Provisional |
| Geometría de `scenes/maps/test_range.tscn` | Mallas primitivas | Generada por `tools/generate_test_range.gd` | Proyecto OBH | Misma que el proyecto | — | BoxMesh/PrismMesh de Godot |

## Software de terceros
| Componente | Licencia | Uso |
|---|---|---|
| Godot Engine 4.5.1 | MIT | Motor |
| Jolt Physics (integrado en Godot) | MIT | Física |
| Fuente por defecto del tema de Godot (incluida en el motor) | Licencias de Godot (ver `godot --license` / COPYRIGHT.txt) | UI |

> Pendiente de decisión del propietario: licencia del propio proyecto (no hay LICENSE todavía).
