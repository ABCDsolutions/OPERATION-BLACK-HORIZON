# ADR-0023: Pipeline de arte offline, personajes con esqueleto y arma con brazos

- Estado: Aceptado (2026-12-03). Sustituye a ADR-0019 en lo visual (las primitivas sólo quedan como colisión y
  depuración) y amplía ADR-0021 (también se admiten CC-BY con créditos).

## Contexto
El usuario revocó la aceptación visual de M11/M12: todo lo visible eran cajas y esferas. Hacen falta modelos glTF
PBR, personajes con esqueleto y animaciones, y brazos en primera persona. El entorno en la nube no tiene Blender
con interfaz ni GPU, y no queremos editar modelos a mano sin poder repetirlo.

## Decisión
- **Blender por línea de comandos** (`pip install bpy` en un entorno virtual) con scripts versionados en
  `tools/art/`: `prepare_ph.py` (vegetación, rocas y props de Poly Haven: decimado, texturas a 1K, alfa empaquetado),
  `build_houses.py` (casas, muro y pozo modelados por código con texturas PBR de Poly Haven), `build_characters.py`
  (personajes Quaternius CC0 con uniformes, retargeting de animaciones y la vista en primera persona) y
  `ph_license_rows.py` (filas de licencia). Los originales no se versionan; los scripts son la receta.
- **Licencias**: CC0 o CC-BY, cada archivo registrado en `docs/ASSET_LICENSES.md` antes del commit.
- **NPC**: la IA (`NpcAgent`) no conoce el modelo. `NpcVisual` instancia el `.glb` que indica
  `resources/characters/*.tres`, conduce un `AnimationTree` (locomoción por velocidad, postura, disparo, recarga,
  muerte) leyendo el estado del agente. Las zonas de impacto siguen en `HumanoidBody` (jugabilidad), ocultas. Sin modelo, queda el cuerpo de
  primitivas de siempre (pruebas y depuración).
- **Arma en primera persona**: un único `viewmodel_horizon.glb` con brazos, las 3 armas, un vacío `Eye` y vacíos
  `Muzzle_<id>`. Las animaciones `fp_idle_<id>` y `fp_reload_<id>` se hornean con IK en Blender con la mira alineada
  con el ojo. `Weapon` coloca el ojo en el origen de la cámara; balanceo, oscilación al andar y retroceso siguen
  siendo procedurales. Si falta el `.glb`, usa el arma de primitivas anterior.
- **Importación**: los JPG que escribe Blender llevan un segmento COM que el importador de Godot rechaza; se
  eliminan al exportar (`strip_jpeg_comments`). Las hojas usan alpha-test (corte 0,3) con alfa dilatado.

## Consecuencias
- Repositorio mucho mayor (~300 MB de modelos y texturas). Ningún archivo supera 20 MB.
- Los modelos se rehacen con los scripts, pero hace falta volver a descargar los originales (URL en la tabla).
- El arma con brazos reutiliza el retroceso ante paredes que ya tenía `Weapon` (rayo hacia delante).
