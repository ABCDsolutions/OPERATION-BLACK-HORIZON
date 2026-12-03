# Tareas

Formato: `- [ ] [Rol] descripción (hito)`. Marcar `[x]` sólo con verificación.

## Hecho (M0–M1)
- [x] [Architect] Estructura de proyecto Godot 4.5.1, Jolt, Forward+, autoloads mínimos (M0)
- [x] [Architect] ADR 0001–0009 (M0)
- [x] [Director] Documentos de diseño iniciales (M0)
- [x] [QA] Runner de pruebas headless + CI GitHub Actions (M0)
- [x] [Gameplay] Controlador FPS: inercia, posturas con comprobación de espacio, carrera, paso lento, salto, inclinación con colisión (M1)
- [x] [Gameplay] Estamina con agotamiento, carga y recuperación por postura (M1)
- [x] [Gameplay] Señal de pasos con nivel de ruido para la IA (M1)
- [x] [UI] HUD minimal con brújula, menú principal, pausa, ajustes con persistencia (M1)
- [x] [Performance] Presets gráficos, benchmark automatizado y script de matriz (M1)
- [x] [Level] Campo de pruebas generado (pista 100 m, rampas 15–60°, escaleras, túneles, coberturas, edificio de 2 plantas, contenedores, campo de objetos) (M1)

- [x] [Architect] ADR-0010 combate (M2)
- [x] [Gameplay] `WeaponData` + 3 armas ficticias (AR-K7 Kestrel, CX-11 Lince, DMR-30 Halcón) (M2)
- [x] [Gameplay] Balística por segmentos con caída, arrastre y penetración; retroceso, dispersión, apuntado, mira, recarga por cargadores (M2)
- [x] [Gameplay] Arma en primera persona procedural: balanceo, respiración, retroceso visual, recarga, evitar paredes (M2)
- [x] [Gameplay] `HealthComponent` por zonas, sangrado, vendaje, lesiones, caída, muerte (M2)
- [x] [Gameplay] Interacción: puertas, cajas de munición, armeros (M2)
- [x] [Gameplay] Inventario con cargadores individuales y peso → carga (M2)
- [x] [Level] Galería de tiro 25–200 m, muros de penetración, armería junto al spawn, puertas en el edificio (M2)
- [x] [Art] Sonidos provisionales sintetizados (disparos, mecánica, pasos, impactos, puerta, vendaje) (M2)
- [x] [QA] 47 pruebas nuevas de combate, salud, inventario y balística (M2)

- [x] [Architect] ADR-0011 estructura del NPC (M3)
- [x] [AI] `NpcAgent` con salud por zonas, arma (misma balística), locomoción directa, agacharse, recarga, muerte (M3)
- [x] [AI] `NpcIdentity` + personalidad, facciones y relaciones; 7 identidades en `resources/npc/` (M3)
- [x] [AI] Memoria con certeza que decae, estado emocional (estrés/moral), Utility AI con histéresis (M3)
- [x] [AI] Conductas: patrullar, vigilar, investigar, cubrirse, atacar, huir; radio entre aliados; aliado caído (M3)
- [x] [AI] Overlay de depuración (F4, `--ai-debug`) (M3)
- [x] [Art] Humanoide placeholder con zonas compartido por dianas y NPC (`HumanoidBody`) (M3)
- [x] [Gameplay] El jugador recibe impactos por zonas según altura (M3)
- [x] [Level] Puesto enemigo con 4 NPC y 2 rutas de patrulla (M3)
- [x] [QA] 18 pruebas nuevas de IA (7 unitarias + 11 escenarios de integración) (M3)

## Pendiente inmediato (necesita al usuario, en la máquina objetivo)
- [ ] [Performance] Ejecutar `tools/benchmark.sh` en la GTX 1650 y registrar resultados en PROJECT_STATE.md → confirmar o cambiar ADR-0002
- [ ] [QA] Prueba manual de movimiento (TEST_PLAN §3), combate (§4), NPC (§5), sigilo (§6) y escuadra (§7); ajustar `.tres`

## Hecho (M4)
- [x] [Architect] ADR-0012 percepción y navegación
- [x] [AI] `VisionSensor`: cono, periferia, distancia, oclusión, detección gradual por postura/movimiento/experiencia/alerta
- [x] [AI] Oído con `NoiseEvents`: pasos, disparos, muros que amortiguan; supresión por balas cercanas
- [x] [AI] `NavigationAgent3D` + malla horneada en el generador; locomoción directa como respaldo
- [x] [AI] Búsqueda en la última posición conocida con 3 puntos; cadáveres aliados generan sospecha
- [x] [AI] Atacar sólo con línea de tiro; si no, acercarse a investigar
- [x] [Level] Puesto enemigo amurallado (escenario de sigilo) y sacos terreros
- [x] [QA] 16 pruebas nuevas (12 de percepción en escena, 2 de modelo, 1 de memoria, 1 del mapa)

## Hecho (M5)
- [x] [Architect] ADR-0013 escuadrón y órdenes
- [x] [AI] `Squad`: seguir en formación (columna/cuña/línea) con sectores, mantener, mover a, reagrupar, ROE
- [x] [AI] Sanitaria cura al jugador; todos los NPC se vendan; nunca disparan a través de un aliado
- [x] [AI] Avisos: contacto (rumbo y distancia), recargando, herido, baja, fuego amigo
- [x] [UI] Menú radial (V) y panel de escuadra en el HUD
- [x] [Level] Ivek, Ferreira y Okafor junto al spawn del campo de pruebas
- [x] [QA] 14 pruebas nuevas (4 unitarias + 10 de escuadrón en escena)

## Hecho (M6)
- [x] [Architect] ADR-0014 sistema de misiones
- [x] [Gameplay] Datos de misión, objetivos (REACH, ELIMINATE, INTERACT, DEFEND_FOR, SURVIVE_FOR, AVOID_DETECTION), eventos, grupos con semilla
- [x] [Gameplay] `MissionState` puro + `MissionManager` en el mapa; fallo por muerte, bajas o tiempo; informe
- [x] [UI] Briefing, objetivos en HUD, marcador en la brújula, informe con repetir (misma semilla)
- [x] [Level] Anclas en el campo de pruebas; misión "Ejercicio Cerrojo"; `--mission`/`--seed`
- [x] [QA] 13 pruebas nuevas (6 unitarias + 7 de misión en el mapa real)

## Hecho (M7)
- [x] [Architect] ADR-0015; generadores sobre `tools/map_builder.gd`
- [x] [Level] Mapa "Valle Seco" 400×400 m generado (aldea, granja, loma, torre, bosque/arbustos, carretera, muros)
- [x] [Narrative] Operación Valle Seco con briefing, mensajes de radio y 5 civiles con nombre
- [x] [AI] Civiles: facción neutral, pánico y refugio; matar civiles sale en el informe y falla la misión a las 2 muertes
- [x] [Gameplay] 12 enemigos en 4 grupos (control, patrullas, granja, torre, centinela), 3 compañeros, misión completa
- [x] [Performance] Árboles y arbustos con MultiMesh; recorrido de benchmark propio (`MAP=valley`) — **sin medir en GPU**
- [x] [QA] 5 pruebas del valle (población y anclas, inserción sin detección, pánico, víctimas civiles, recorrido completo)

## Hecho (M8)
- [x] [Architect] ADR-0016 base de operaciones
- [x] [Gameplay] Base: briefing de la operación elegida, selección de equipo (arma, cargadores, vendas) con peso
- [x] [Gameplay] Estado del escuadrón entre operaciones (heridos se pierden una, caídos no vuelven) y vuelta a la base
- [x] [UI] Pantalla de base por código con `UiStyle`
- [x] [QA] 8 pruebas (4 unitarias + 4 del bucle base → operación → base)

## Hecho (M9)
- [x] [Architect] ADR-0017 condiciones y variaciones
- [x] [World] Hora del día y clima como datos (`Conditions`); cielo, sol/luna, niebla y lluvia (`WorldConditions`)
- [x] [AI] Vista según luz y visibilidad; oído de pasos según lluvia; linterna del jugador
- [x] [Gameplay] Variaciones por semilla: hora, clima, conjuntos de variantes (tirador, torre, ruta de la granja)
- [x] [Gameplay] Eventos con probabilidad y momento variables; cambio de clima por evento; patrulla errante
- [x] [QA] 9 pruebas (4 unitarias + 5 en escena: noche/linterna, niebla, lluvia, determinismo, eventos)

## Hecho (M10)
- [x] [Architect] ADR-0018 campaña y guardado
- [x] [Gameplay] Campaña "El paso de Dorrak" con desbloqueo en orden; progreso en la base
- [x] [Gameplay] Guardado JSON versionado en `user://campaign.save`, autoguardado, continuar/nueva campaña
- [x] [Gameplay] Reservas que sustituyen a los caídos y despliegan en cualquier mapa
- [x] [QA] 4 pruebas nuevas y 2 ampliadas (ida y vuelta, versiones, desbloqueo, reservas, carga desde disco)

## Hecho (M11)
- [x] [Architect] ADR-0019 arte y audio propios
- [x] [Art] Texturas propias generadas con normales; materiales triplanares en el valle
- [x] [Art] Audio espacial: muestra lejana, oclusión por muros, reverberación exterior/interior, ambiente por condiciones
- [x] [Art] Siluetas: casco, chaleco y mochila en soldados
- [x] [UI] Chasquido de radio con avisos y mensajes
- [x] [QA] Prueba de registro de assets, texturas repetibles, buses, reglas de propagación (6 pruebas)

## Pendiente de M11 (bloqueado o manual)
- [x] [Art] Grabaciones y texturas CC0 reales: texturas ambientCG, disparos FFSL, pasos y ambientes de OpenGameArt (0.12.1)
- [ ] [Art] Recarga, cerrojo, selector, impactos, puerta y vendaje siguen sintetizados (no hay grabaciones CC0 identificables sin escucharlas)
- [ ] [Art] Texturas para armas y hojas (las armas siguen greybox)
- [ ] [Art] Animaciones de personajes con esqueleto (sin modelos todavía)
- [ ] [AI] Voces habladas de los NPC
- [ ] [QA] Escuchar el audio (nunca escuchado)

## Hecho (M12)
- [x] [Architect] ADR-0020 exportación y rendimiento
- [x] [Performance] Distancia de vista y de vegetación por preset; vegetación del valle en celdas de 64 m
- [x] [Performance] Interpolación de física opcional (ajustes)
- [x] [Build] `export_presets.cfg` Linux x86_64 y `tools/export_linux.sh` con prueba de humo del ejecutable
- [x] [Performance] Medido el coste de script de 20 NPC en el contenedor (~0.7 ms/fotograma): sin LOD de IA por ahora

## Pendiente de M12 (manual o máquina objetivo)
- [ ] [Performance] `tools/benchmark.sh` y `MAP=valley tools/benchmark.sh` en la GTX 1650 (decide ADR-0002)
- [ ] [QA] Ejecutar el build exportado en el PC del usuario
- [ ] [Build] Exportación en la CI (requiere cachear ~1 GB de plantillas)
- [ ] [Performance] LOD de IA o de sombras sólo si el benchmark real lo pide

## Reconstrucción visual (overhaul, rama `overhaul/visual-quality`)
- [x] [Art] Auditoría visual (`docs/VISUAL_AUDIT.md`)
- [x] [Architect] ADR-0022 Terrain3D y ADR-0023 pipeline de arte, NPC y arma con brazos
- [x] [Art] Pipeline offline con Blender por línea de comandos (`tools/art/`)
- [x] [Level] Zona de prueba 60×60 m (`tools/generate_slice.gd`): terreno con relieve, calle, 2 casas, pozo, muros, props, vegetación
- [x] [AI] `NpcVisual`: modelos con esqueleto y `AnimationTree` separados de la IA (aliado, centinela, civil)
- [x] [Gameplay] Arma en primera persona con brazos, reposo y recarga animados por arma
- [x] [Art] Cielo HDRI, AgX, sol neutro; `WorldConditions` escala los valores del mapa
- [x] [UI] HUD con paneles legibles
- [x] [Gameplay/Art/UI] Sangre, heridas, impactos con calcomanías, props rompibles y HUD gráfico (ADR-0024)
- [x] [Level/Gameplay/Art] Zona con 8 enemigos y jugador solo, props sueltos con física, recarga visible, armas texturizadas, tobillos sin huecos
- [ ] [Director] **Aprobación visual del usuario** de la zona de prueba (bloquea todo lo siguiente)
- [ ] [Performance] Benchmark de la zona de prueba en la GTX 1650 (`MAP=slice`)
- [ ] [Level] Extender al valle y al campo de pruebas tras la aprobación
- [ ] [Art] Brazos: la manga cortada asoma abajo a la izquierda; mejor cerrar el corte en el modelo
- [ ] [Build] Compilar Terrain3D para Windows si se exporta a Windows

- [x] [Arte / IA / Gameplay / QA] Ajustar uniones de personajes y respuesta visual por disparo. Propiedad: Arte (assets/characters, assets/effects, tools/art, docs/ASSET_LICENSES.md), IA (scripts/ai), Gameplay (scripts/combat), QA (docs/TEST_PLAN.md).

## Deuda técnica conocida
- [ ] Colisión tumbado = cápsula vertical de 0.6 m (debería ser alargada) → revisar en M2/M4
- [ ] Escaleras con rampa de colisión invisible (no hay *step-up* en CharacterBody3D)
- [ ] Interpolación de física disponible pero desactivada por defecto: probar en monitores >60 Hz (M12)
- [ ] Aviso interno de Jolt "job system exceeded the maximum number of jobs" aparece una vez por ejecución de la suite headless (4 núcleos, no en el juego normal) — no afecta a resultados; vigilar
- [ ] UI construida por código; migrar a escenas/tema cuando haya diseño visual definitivo (M11)
- [ ] Zonas del jugador por altura del impacto (sin brazos); suficiente hasta tener modelo de cuerpo (M11)
- [ ] Los NPC no abren puertas: interiores con puertas cerradas no son navegables para ellos
- [ ] Percepción sin ocultación parcial por vegetación; sin voces habladas; caen con una animación simple sin ragdoll
- [ ] Los NPC reconocen los ruidos de aliados sin verlos (simplificación)
- [ ] La hora no avanza durante una operación; sin visión nocturna ni bengalas (M9)
- [ ] Ejecutar sólo `tools/run_tests.sh conditions` (unitarias + escena juntas) avisa de que `conditions.gd` sigue en uso al salir; la suite completa sale limpia. Causa sin identificar
- [ ] Modelos de armas greybox y sin manos en los mapas antiguos (la zona de prueba ya los tiene)
- [ ] Mira telescópica como superposición 2D (sin imagen ampliada real con paralaje)
- [ ] Sonidos sintetizados propios (sin grabaciones reales); oclusión sólo para disparos de NPC
- [ ] Sin arma secundaria, granadas ni slots de chaleco
