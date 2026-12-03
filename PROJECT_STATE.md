# Estado del proyecto

> Documento para retomar el desarrollo **sin historial de conversación**. Actualizar al cerrar cada sesión de trabajo.

- **Última actualización**: 2026-12-03
- **Versión**: 0.13.0-overhaul (reconstrucción visual: zona de prueba)
- **Hito actual**: **Reconstrucción visual** (rama `overhaul/visual-quality`). El usuario revocó la aceptación visual de
  M11/M12 y suspendió las funciones nuevas. Hecha la zona de prueba de 60×60 m (`--map=slice`);
  **siguiente: aprobación visual del usuario** y benchmark en la GTX 1650. No extender a otros mapas antes.
- **Motor**: Godot 4.5.1-stable (estándar). Renderer Forward+ (provisional, ADR-0002). Física Jolt.
- **Repositorio**: el repo es el proyecto Godot (sin subcarpeta `BlackHorizon/`).

## Qué funciona hoy (verificado)
| Funcionalidad | Verificación |
|---|---|
| Arranque, menú principal → campo de pruebas | Ejecutado con Xvfb + render por software (lavapipe/llvmpipe); sin errores de script |
| Movimiento con inercia, carrera, paso lento, posturas, salto, inclinación | 12 pruebas de integración física + unitarias |
| Estamina/agotamiento/carga | 7 pruebas unitarias + integración (carrera gasta) |
| Rampas ≤45° subibles, 60° no; escalera; planta superior del edificio | Pruebas de integración sobre el mapa real |
| HUD (brújula, estamina, postura) | Capturas de pantalla revisadas visualmente (render por software) |
| Presets gráficos y persistencia de ajustes | Pruebas unitarias (viewport y archivo); panel de ajustes **no** probado con ratón real |
| Benchmark | Ejecutado en Forward+, Mobile y Compatibility con lavapipe → el *pipeline* funciona; las cifras no valen (sin GPU) |
| 3 armas, disparo, balística (caída/penetración), retroceso, apuntado, recarga | 12 + 5 unitarias + 16 de integración física |
| Salud por zonas, sangrado, vendaje, lesiones, caída, muerte | 8 unitarias + integración |
| Interacción (puertas, armeros, munición), inventario con peso | Unitarias + integración |
| Arma en primera persona, mira, HUD de combate | Capturas revisadas (render por software) |
| NPC: identidad, facciones, memoria, emociones, cerebro Utility AI | 7 pruebas unitarias |
| NPC: patrulla, no omnisciencia, aviso por radio, ataque, cobertura, huida, moral, recarga | 11 escenarios de integración física |
| Puesto enemigo y depuración F4 | Capturas revisadas (render por software); prueba de estructura del mapa |
| NPC: vista gradual, oído, supresión, búsqueda, navegación | 12 escenarios de percepción en escena + 3 unitarias |
| Puesto amurallado: no detecta al jugador en el spawn | Prueba de integración sobre el mapa real (12 s) |
| Escuadra: formación, órdenes, ROE, avisos, disciplina de fuego, sanitaria | 10 escenarios en escena + 4 unitarias |
| Misiones: objetivos, eventos, semillas, fallo, informe | 6 unitarias + 7 en el mapa real |
| Mapa "Valle Seco" 400×400 m, 12 enemigos, 5 civiles, Operación Valle Seco | 5 pruebas en el mapa real; capturas revisadas (render por software); generador determinista |
| Civiles: pánico y refugio, penalización por víctimas | Pruebas en el mapa real |
| Base de operaciones: equipo, escuadra entre operaciones, informe archivado | 4 unitarias + 4 de integración; captura revisada |
| Hora y clima por semilla, efecto en la percepción, linterna, variantes, eventos | 4 unitarias + 5 en escena; capturas de noche, niebla y lluvia (render por software) |
| Campaña, guardado JSON con autoguardado, reservas | 7 unitarias + 5 de integración (incluye recarga desde disco) |
| Texturas propias, audio espacial, ambiente, equipo de soldados | 5 unitarias + 1 en el mapa; capturas revisadas; **audio nunca escuchado** |
| Exportación Linux (`tools/export_linux.sh`) | Exportado en la nube (binario 70 MB + PCK 5 MB); el ejecutable arranca y completa un benchmark corto en ambos mapas (render por software) |
| Distancias por preset, vegetación por celdas, interpolación opcional | 2 pruebas (ajustes y mapa real) |
| Suite completa | `tools/run_tests.sh` → **189 passed, 0 failed**, log sin `SCRIPT ERROR`/`ERROR:` |

## Reconstrucción visual (0.13.0-overhaul)
| Pieza | Estado y verificación |
|---|---|
| Auditoría | `docs/VISUAL_AUDIT.md` |
| Zona de prueba `scenes/maps/slice.tscn` (`tools/generate_slice.gd`) | Terreno Terrain3D con valle, calle de tierra, cunetas; 2 casas con interior, pozo, muros, props, árboles, rocas, hierba. Capturas revisadas (render por software) |
| Personajes con esqueleto (aliado Horizon, centinela Dorrak, civil) | Andan y miran con `AnimationTree`; capturas. Suite de IA sin cambios de comportamiento |
| Brazos y arma en primera persona | Reposo y recarga horneados por arma, punto rojo en el HUD al apuntar; capturas cadera/apuntado |
| Correcciones de personajes y disparos | Capturas en la GT 1030 con pantalla virtual y audio desactivado: civil, muñeca en primera persona, aliado agachado y secuencias de disparo propio y del aliado. 189 pruebas aprobadas en tres ejecuciones (177 + 5 + 7). Pendiente valoración al jugar. |
| Luz | HDRI + AgX + sol neutro; `WorldConditions` escala lo que define el mapa |
| HUD | Gráfico (postura, muñeco de daño, salud, munición, marcador de impacto, dirección del daño); capturas con `tools/capture_fx.gd` |
| Sangre, heridas, impactos, rompibles (ADR-0024) | Prueba automática `test_props_break_and_impacts_leave_marks` y capturas; pendiente valoración al jugar (TEST_PLAN OV-08) |
| Combate en la zona (8 enemigos, jugador solo), props sueltos con física, armas texturizadas, recarga visible (ADR-0025) | Pruebas `test_alone_against_the_militia` y `test_loose_props_move_and_fall`; capturas. El usuario rechazó la ronda anterior el 2026-12-03; pendiente nueva valoración (TEST_PLAN OV-09) |
| Rendimiento | **Sin medir** en la GTX 1650 (`MAP=slice tools/benchmark.sh`) |
| Aspecto | **Pendiente de aprobación del usuario** (TEST_PLAN §14b) |

Limitaciones conocidas de la zona: la manga del antebrazo izquierdo asoma abajo a la izquierda en cadera; la hierba
alta es escasa vista de cerca; Terrain3D sólo con binarios Linux; mapas antiguos (campo de pruebas, valle) siguen con
el arte anterior salvo personajes, arma con brazos, HUD y luz, que son compartidos.

## Qué NO está verificado (pendiente en la máquina objetivo)
1. Rendimiento real en GTX 1650 → `tools/benchmark.sh` (decide ADR-0002).
2. Sensaciones de control con ratón/teclado reales (inercia, sensibilidad, balanceo) → TEST_PLAN.md §3.
3. Menús con ratón real, pantalla completa, vsync, F11.
4. Audio: hay sonidos provisionales sintetizados, **nunca escuchados** (el contenedor no tiene salida de audio).
5. Sensación de disparo (retroceso, peso, zoom) y si disparar es divertido → TEST_PLAN.md §4.
6. Combate contra los NPC: dificultad, credibilidad, rendimiento con 4 NPC → TEST_PLAN.md §5.
7. Sigilo: si la detección se siente justa → TEST_PLAN.md §6.
8. Escuadra y menú radial → TEST_PLAN.md §7.
9. Misión Ejercicio Cerrojo completa → TEST_PLAN.md §8.
10. Operación Valle Seco: ritmo, dificultad, si es divertida, y su rendimiento (`MAP=valley tools/benchmark.sh`) → TEST_PLAN.md §9.
    El ROADMAP pedía probarla a mano antes de M8; el usuario pidió seguir con M8–M12 sin esperar.
11. Base de operaciones con ratón real → TEST_PLAN.md §10.
12. Noche/niebla/lluvia: legibilidad y rendimiento (partículas de lluvia) en la GTX 1650 → TEST_PLAN.md §11.
13. Campaña completa con cierre y "Continuar" → TEST_PLAN.md §12.
14. Audio y texturas de M11 → TEST_PLAN.md §13. Desde 0.12.1 los disparos, pasos, ambientes y texturas (salvo hojas) son CC0 reales
    (descargados en un PC del usuario; `tools/prepare_cc0_assets.py`). **Nunca escuchados**: sólo se revisaron formas de onda.
15. Build exportado y benchmark real → TEST_PLAN.md §14. Coste de script de 20 NPC medido sólo en el contenedor (~0.7 ms/fotograma).

## Cómo continuar (nueva sesión)
1. Leer `CLAUDE.md`, `AGENTS.md`, este archivo y `docs/TASKS.md` (secciones "Pendiente").
2. Instalar Godot 4.5.1 si no está (`godot --version`). En la nube sin GPU: también `xvfb-run` para capturas.
3. `godot --headless --path . --import` y `tools/run_tests.sh` → debe dar 189/189.
4. Todos los hitos M0–M12 están en código. En curso la reconstrucción visual: esperar la aprobación del usuario de la
   zona de prueba (`godot --path . -- --map=slice`) antes de extender el arte nuevo (ver CLAUDE.md, ADR-0022/0023).
5. Exportar: plantillas 4.5.1 en `~/.local/share/godot/export_templates/4.5.1.stable/` y `tools/export_linux.sh`.

## Puntos de extensión ya preparados
- `PlayerController.footstep(pos, loudness)` y `PlayerEquipment.gunshot(pos, loudness)` → percepción auditiva (M4).
- Nuevas misiones = nuevos `.tres` en `resources/missions/` sobre cualquier mapa con las anclas necesarias.
- Nuevos mapas: `tools/generate_*.gd` sobre `tools/map_builder.gd` (ADR-0015).
- Identidades Horizon (`resources/npc/horizon_*.tres`) con relaciones → escuadrón (M5).
- Interfaz `prompt(user)`/`interact(user)` → objetos de misión (M6).
- `Compass.bearing()` → marcadores de objetivos (M6).
- Capas de colisión en ARCHITECTURE.md §4 (capa 4 = cuerpos de NPC).

## Problemas conocidos
Ver "Deuda técnica conocida" en `docs/TASKS.md` (colisión tumbado simplificada, escaleras con rampa, física 60 Hz con
interpolación opcional, aviso esporádico de Jolt en headless, UI por código).

## Entorno en el que se construyó esta versión
Contenedor en la nube Ubuntu 24.04, 4 CPU, 16 GB, **sin GPU**. Godot 4.5.1 descargado de las releases oficiales de GitHub;
`mesa-vulkan-drivers` instalado en el contenedor para Vulkan por software; numpy (ya presente) para `tools/generate_sfx.py`.
Nada se instaló en la máquina del usuario.
