# CLAUDE.md — Instrucciones permanentes del proyecto

Operation Black Horizon: FPS táctico militar semirrealista, un jugador, offline. Godot 4.5.1 + GDScript.
Antes de trabajar, lee **PROJECT_STATE.md** (estado real y siguiente paso) y **docs/TASKS.md**.

## Prioridades (en este orden)
1. Jugabilidad 2. Inteligencia artificial 3. Inmersión 4. Estabilidad 5. Rendimiento 6. Calidad visual 7. Cantidad de contenido.

## Reconstrucción visual (desde 2026-12-03)
- El usuario revocó la aceptación visual de M11/M12. **Nuevas funciones suspendidas** hasta aprobar la zona de prueba
  (`scenes/maps/slice.tscn`); no extender el nuevo arte al resto de mapas sin su aprobación explícita.
- Primitivas (`BoxMesh`, `CylinderMesh`…) sólo como colisión o depuración, nunca como visual final.
- Assets glTF/GLB PBR, CC0 o CC-BY. Terrain3D (ADR-0022) sólo tiene binarios Linux y lleva un parche propio
  (`addons/terrain_3d/obh_shader_bounds.patch`) necesario para renderizar con lavapipe.
- Godot rechaza los JPG con segmento COM que escribe Blender: los scripts de `tools/art/` lo quitan al exportar.

## Reglas de trabajo
- Nada existe sólo en documentación. Si un documento describe algo no implementado, debe marcarlo como **(diseño, no implementado)**.
- **Nunca inventes resultados de pruebas.** Distingue siempre: pruebas automatizadas, comprobaciones estáticas, pruebas manuales pendientes.
- "Funciona técnicamente" ≠ "es divertido". La diversión sólo se afirma tras prueba manual del usuario.
- Cada hito termina con un build ejecutable, pruebas en verde y PROJECT_STATE.md + CHANGELOG.md actualizados.
- Decisiones de arquitectura relevantes → nuevo ADR en `docs/adr/` (numeración correlativa, nunca reescribir uno aceptado: se sustituye con otro).
- Evita sobreingeniería: sin capas ni abstracciones que no tengan un segundo uso real a la vista.
- No copies propiedad intelectual (nombres, mapas, personajes, assets) de otros juegos.
- Todo asset externo se registra en `docs/ASSET_LICENSES.md` **antes** del commit (origen, autor, licencia, URL).
- Pide autorización antes de: instalar paquetes globales en la máquina del usuario, usar sudo, borrar archivos ajenos al proyecto, descargar recursos de procedencia dudosa, compras o acciones irreversibles.

## Convenciones de código
- Código, identificadores y comentarios de código en **inglés**; documentación y textos de UI en **español**.
- GDScript con tipado estático (`var x := ...`, `-> void`, parámetros tipados).
- `class_name` sólo para clases que otros scripts referencian.
- Lógica pura (cálculos, reglas) en `RefCounted`/`Resource` sin dependencias de escena → testeable en unitarias.
- Nodos leen datos de `Resource` configurables (`resources/`), no constantes mágicas.
- Señales para comunicar hacia arriba/afuera; llamadas directas hacia abajo. Sin bus de eventos global hasta que haga falta (ver ADR-0004).
- Autoloads mínimos: hoy sólo `InputBindings` y `GameSettings`.
- Convención de mundo: 1 unidad = 1 m, norte = −Z, este = +X. Rumbos en grados horarios desde el norte (`Compass`).
- Capas de colisión: 1 = mundo, 2 = jugador (ver ARCHITECTURE.md para la tabla completa).

## Comandos
```bash
godot --headless --path . --import                                        # importar / refrescar caché de clases
tools/run_tests.sh [filtro]                                               # pruebas (falla con errores del motor)
godot --headless --path . --script res://tools/generate_test_range.gd    # regenerar el campo de pruebas
godot --headless --path . --script res://tools/generate_valley.gd        # regenerar el mapa "Valle Seco"
godot --headless --path . --script res://tools/generate_slice.gd         # regenerar la zona de prueba visual (Terrain3D)
python3 tools/generate_textures.py && python3 tools/generate_sfx.py          # regenerar texturas y sonidos propios
python3 tools/generate_fx_textures.py                                         # regenerar texturas de sangre, impactos y partículas
python3 tools/generate_weapon_textures.py                                      # regenerar texturas de metal, polímero y goma de las armas
python3 tools/prepare_cc0_assets.py /ruta/originales                          # rehacer los assets CC0 desde los originales (ver docs/ASSET_LICENSES.md)
godot --path . -- --range                                                 # jugar el campo de pruebas
godot --path . -- --mission=<id> [--seed=N]                               # jugar una misión de resources/missions/
godot --path . -- --map=slice                                             # jugar la zona de prueba de la reconstrucción visual
godot --path . --fixed-fps 60 -- --screenshot=/ruta/captura.png --view=x,y,z,rumbo,pitch # captura (fixed-fps: con render lento la simulación no se adelanta; --frames=N, --aim, --weapon=<id>)
xvfb-run -a godot --path . --fixed-fps 60 --script res://tools/capture_fx.gd -- --out=/ruta/fx  # capturas de impactos, sangre, rompibles y HUD
godot --path . --rendering-method forward_plus -- --benchmark --preset=high
tools/benchmark.sh                                                        # matriz completa (máquina objetivo)
tools/export_linux.sh                                                     # build Linux en build/linux + prueba de humo
MAP=slice tools/benchmark.sh                                              # benchmark de la zona de prueba
```
Pipeline de arte (Blender por línea de comandos: `python -m venv ~/bpyenv && ~/bpyenv/bin/pip install bpy`; los originales
de Poly Haven/Quaternius se descargan aparte, ver `docs/ASSET_LICENSES.md`):
```bash
~/bpyenv/bin/python tools/art/prepare_ph.py <dir_polyhaven>                # vegetación, rocas y props → assets/models/
~/bpyenv/bin/python tools/art/build_houses.py <dir_polyhaven>              # casas, muro y pozo → assets/models/buildings/
~/bpyenv/bin/python tools/art/build_characters.py <dir_fuentes> <dir_polyhaven> [all|viewmodel|horizon|dorrak|civilian] # personajes y brazos → assets/characters/
python3 tools/art/ph_license_rows.py <dir_polyhaven>                        # filas de licencia de Poly Haven
```
En entornos sin GPU: `xvfb-run -a -s "-screen 0 1920x1080x24" godot ...` (renderiza por software con llvmpipe/lavapipe; útil para capturas, **no** para medir rendimiento).

## Definición de "hecho"
1. El proyecto arranca sin errores (`SCRIPT ERROR`/`ERROR:`) en el log.
2. `tools/run_tests.sh` en verde (y la CI).
3. Funcionalidad verificada (automática o, si no es posible, listada como prueba manual pendiente en TEST_PLAN.md).
4. Documentación actualizada (PROJECT_STATE, CHANGELOG, TASKS y el documento de diseño afectado).
5. Commit con mensaje descriptivo en una rama; PR hacia `main`.
