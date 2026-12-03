# Changelog

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/). Versionado `0.<hito>.<parche>`.

## Cambios locales pendientes de versión

- **Zona de prueba como combate**: 8 milicianos Dorrak (patrullas, guardias dentro de las casas y un tirador) y el
  jugador solo, sin escuadra ni civil. El jugador empieza a ~60 m al sur, tras un muro de piedra en L que lo oculta
  de toda la calle (prueba de línea de visión).
- **Física de props** (ADR-0025): los props sueltos (barriles, bidones, cubos de basura, neumáticos…) se mueven al dispararles;
  lo que estaba encima de algo que se rompe cae en vez de quedarse flotando. Más de 30 props se rompen (también mesas,
  bancos, estanterías, cajones, escalera, caja de herramientas, máscara de gas, munición). Los fragmentos se
  desploman donde estaba el objeto en vez de salir volando.
- **Sangre legible a distancia**: nube roja hacia el tirador, gotas más grandes y heridas el doble de grandes.
- **Recarga visible**: el arma sube y se inclina para que se vean las manos cambiando el cargador.
- **Arma con materiales**: metal con arañazos, polímero punteado y goma (texturas propias,
  `tools/generate_weapon_textures.py`), proyectadas en triplanar porque los modelos no tienen UV. También en los NPC.
- **Personajes**: el pantalón va metido en la bota; ya no quedan huecos en los tobillos.
- El HUD no anuncia la escuadra cuando vas solo. 193 pruebas.
- **Sangre y heridas**: cada impacto en un cuerpo lanza niebla y salpicadura, mancha la pared de detrás y gotea en el
  suelo; la herida queda pegada al hueso alcanzado y el caído deja un charco que crece. Texturas propias
  (`tools/generate_fx_textures.py`). ADR-0024.
- **Impactos**: agujeros con relieve, polvo, esquirlas y chispas según el material.
- **Objetos rompibles** en la zona de prueba (29: cajas, cántaros, cubos, cestas, sillas, latas…): se rompen a tiros en
  fragmentos con su propio material, con polvo y sonido.
- **HUD gráfico** en vez de texto: silueta de postura, muñeco con el daño por zonas, salud en segmentos, aguante, gota de
  sangrado, munición en muescas con cargadores y modo de fuego, marcador de impacto (rojo si mata), arcos de dirección
  del daño y viñeta de sangre. `tools/capture_fx.gd` hace capturas de referencia de todo ello. 191 pruebas.
- **Puertas**: al abrirlas el colisionador se quedaba cerrado (sólo giraba la malla) y la puerta se abría hacia quien la usaba. Ahora la puerta gira su propio transform alrededor de la bisagra y se aleja del jugador; nueva prueba que entra en las dos casas de la zona de prueba. 190 pruebas.
- Ajustados los bajos de la ropa, los puños y el volumen de la mochila Horizon. La pose agachada conserva el fusil en las manos.
- Cada tiro muestra un fogonazo en el cañón y un impulso de retroceso en primera y tercera persona.

## [0.13.0-overhaul] — 2026-12-03
### Cambiado (reconstrucción visual; aceptación visual de M11/M12 revocada por el usuario)
- **Auditoría visual** en `docs/VISUAL_AUDIT.md`.
- **Zona de prueba de 60×60 m** (`scenes/maps/slice.tscn`, `tools/generate_slice.gd`, `--map=slice`): terreno
  Terrain3D con valle, calle de tierra y cunetas (ADR-0022); dos casas con tejado a dos aguas y azotea, marcos,
  contraventanas e interiores; pozo, muros de piedra seca, props, árboles, rocas, hierba y arbustos de Poly Haven.
- **Personajes con esqueleto** (Quaternius CC0) y `AnimationTree` en todos los NPC mediante `NpcVisual`, separado de
  la IA (ADR-0023). Las zonas de impacto siguen en `HumanoidBody`, ahora invisibles cuando hay modelo.
- **Arma en primera persona con brazos**: modelos propios de las 3 armas, reposo y recarga animados, cristal de la
  óptica transparente y punto rojo al apuntar (sin óptica de aumento).
- **Luz**: cielo HDRI, AgX, sol neutro; `WorldConditions` escala los valores base del mapa en vez de imponerlos.
- **HUD**: paneles oscuros con borde, texto más grande con contorno, brújula neutra.
- Pipeline de arte reproducible con Blender por línea de comandos (`tools/art/`); todos los assets en
  `docs/ASSET_LICENSES.md`. `DevAutomation`: `--map=<nombre>` y `--frames=<n>`. `MAP=slice tools/benchmark.sh`.
- Pendiente: aprobación visual del usuario y benchmark en la GTX 1650.

## [0.12.1] — 2026-12-03
### Cambiado
- **Assets CC0 reales** (registrados en `docs/ASSET_LICENSES.md`):
  - Texturas PBR 1K de ambientCG (color, normal, rugosidad) para suelo, enlucido, piedra, hormigón, madera y corteza
    en `assets/textures/cc0/`; el valle las usa con mapa de rugosidad. Las hojas siguen siendo propias.
  - Disparos grabados de The Free Firearm Sound Library (fusil, carabina, DMR y disparo lejano), pasos en tierra de
    Fantozzi y ambientes (viento, pájaros, grillos, lluvia) de OpenGameArt. Recarga, cerrojo, impactos, puerta,
    vendaje y radio siguen siendo sintetizados.
- `tools/prepare_cc0_assets.py` rehace los recortes y niveles desde los originales descargados; los generadores
  propios ya no sobrescriben los archivos CC0.
- `test_textures_tile_seamlessly` comprueba también las texturas CC0 (incluida la rugosidad). 189 pruebas.

## [0.12.0-m12] — 2026-12-02
### Añadido
- **Exportación Linux**: `export_presets.cfg` y `tools/export_linux.sh` (exporta y prueba el ejecutable en los dos mapas).
- Distancia de vista y de vegetación por preset; la vegetación del valle se trocea en celdas de 64 m con fundido.
- Opción "Interpolación de física" en ajustes (desactivada por defecto).
- ADR-0020. 1 prueba nueva y 1 ampliada (189 en total).
 — 2026-12-02
### Añadido
- **Texturas propias** (suelo, enlucido, piedra, hormigón, madera, corteza, hojas) generadas por
  `tools/generate_textures.py`, con mapas de normales; el valle las usa con proyección triplanar.
- **Audio espacial**: disparos lejanos con otra muestra, muros que amortiguan y filtran, reverberación exterior y de
  interiores (cada casa), ambiente por hora y clima (viento, pájaros, grillos, lluvia), chasquido de radio en los avisos.
- Soldados con casco, chaleco y mochila; civiles sin equipo.
- `test_every_asset_is_registered`: ningún archivo de `assets/` sin registrar. ADR-0019. 6 pruebas nuevas (188 en total).

### Corregido
- Un `preload` de `default_movement.tres` en `NpcAgent` podía llegar sin script según el orden de carga.

## [0.10.0-m10] — 2026-12-02
### Añadido
- **Campaña "El paso de Dorrak"**: Ejercicio Cerrojo → Operación Valle Seco; cada operación se desbloquea al cumplir la
  anterior. La base muestra el progreso y marca las operaciones cumplidas y bloqueadas.
- **Guardado automático** de la campaña (escuadra, equipo, progreso, registro) en `user://campaign.save` tras cada
  operación y al desplegar. Menú principal: "Continuar campaña" y "Nueva campaña" (con confirmación).
- **Reservas**: Duarte, Nkemelu y Sorin sustituyen a los caídos y despliegan junto al jugador en cualquier mapa.
- ADR-0018. 4 pruebas nuevas y 2 ampliadas (182 en total).

### Cambiado
- El menú principal ya no tiene "Base de operaciones": se entra por la campaña.

## [0.9.0-m9] — 2026-12-02
### Añadido
- **Hora del día y clima** (despejado, nublado, lluvia, niebla) elegidos por la semilla de la operación: cielo, sol o
  luna, niebla y lluvia cambian, y también la **percepción de los NPC** (de noche ven peor y más cerca, la niebla corta
  la vista, la lluvia tapa los pasos).
- **Linterna** (L): ilumina, pero de noche te hace tan visible como de día.
- **Variaciones por semilla** en Valle Seco: el tirador cambia de casa, la dotación de la torre puede estar en un control
  de carretera y la patrulla de la granja cambia de ruta.
- **Eventos dinámicos**: una patrulla puede llegar desde el bosque del oeste y la niebla puede entrar a mitad de la
  operación; si ocurren y cuándo depende de la semilla.
- Briefing e informe muestran las condiciones. `--hour=` y `--weather=` para capturas.
- ADR-0017. 9 pruebas nuevas (178 en total).

## [0.8.0-m8] — 2026-12-02
### Añadido
- **Base de operaciones** (menú principal → "Base de operaciones"): lista de operaciones con briefing, inteligencia y
  objetivos conocidos; **equipo** (arma, cargadores, vendas) con peso total y efecto en la velocidad; **escuadra** con el
  estado de cada miembro y registro de operaciones.
- Bucle base → operación → informe → base. Los heridos se pierden la siguiente operación y los caídos no vuelven.
- El informe incluye el estado de cada miembro de la escuadra.
- ADR-0016. 8 pruebas nuevas (169 en total).

### Cambiado
- Las misiones del menú principal se llaman "Misión rápida" y no usan el estado de la base.

## [0.7.0-m7] — 2026-12-02
### Añadido
- **Mapa "Valle Seco"** (400×400 m, generado): aldea de 8 casas con control en la entrada norte, granja con granero,
  loma de observación, colina con torre de vigilancia, muros de piedra, bosques y arbustos, carretera.
- **Operación Valle Seco**: observar, expulsar a la milicia de la aldea, recuperar el libro de claves de la radio,
  registrar el granero (revelado por las claves; llega una fuerza de reacción) y extraer. 12 milicianos en cuatro grupos.
- **Civiles** (5): pasean, entran en pánico con los disparos cercanos, corren a un refugio y se agachan. Matar civiles
  sale en el informe y dos muertes fallan la misión.
- `MAP=valley tools/benchmark.sh` y campo `map` en los resultados del benchmark.
- ADR-0015. 5 pruebas nuevas (161 en total).

### Cambiado
- Los generadores de mapas comparten `tools/map_builder.gd` (el campo de pruebas no cambia).

## [0.6.0-m6] — 2026-12-02
### Añadido
- **Sistema de misiones** por datos: objetivos (llegar, eliminar, interactuar, defender, sobrevivir, no ser detectado)
  con dependencias, secundarios y ocultos; eventos (mensajes de radio, revelar objetivos, refuerzos); grupos de enemigos
  que varían con la **semilla**; fallo por muerte, bajas o tiempo.
- **Briefing**, objetivos en el HUD, **marcador del objetivo en la brújula** e **informe** final con "repetir con la
  misma semilla".
- Misión de ejemplo **Ejercicio Cerrojo** en el campo de pruebas. Menú principal con misiones; `--mission=` y `--seed=`.
- ADR-0014. 13 pruebas nuevas (156 en total).

## [0.5.0-m5] — 2026-12-02
### Añadido
- **Escuadra Horizon** (Ivek "Halcón", Ferreira "Brasa", Okafor "Remedio") que sigue al jugador en formación vigilando
  cada uno su sector.
- **Menú radial de órdenes** (V): seguir, mantener posición, mover a (donde miras), reagrupar, formación (columna, cuña,
  línea), reglas de enfrentamiento (fuego libre, devolver fuego, no disparar) y pedir sanitario.
- **Avisos por radio** en pantalla: contacto con rumbo y distancia, recargando, herido, baja, vendándose, fuego amigo.
- Los NPC se vendan solos cuando sangran y están a salvo; la sanitaria cura al jugador.
- Panel de escuadra en el HUD. ADR-0013. 14 pruebas nuevas (143 en total).

### Cambiado
- Ningún NPC dispara si un aliado está en la línea de tiro.

## [0.4.0-m4] — 2026-12-02
### Añadido
- **Vista de NPC**: detección gradual con línea de visión (los muros la bloquean), cono de visión con periferia, alcance
  diurno de 120 m; influyen la distancia, la postura (tumbado es mucho más difícil de ver), el movimiento, la
  experiencia y si ya están alerta. Sospecha → investigan; confirmación → combaten y avisan por radio.
- **Oído de NPC**: pasos según velocidad y postura, disparos audibles en todo el mapa, muros que amortiguan.
- **Supresión**: las balas que pasan cerca estresan a los NPC y revelan la dirección aproximada del tirador.
- **Navegación** con malla horneada en el generador del mapa; búsqueda en la última posición conocida (3 puntos).
- Cadáveres de aliados generan sospecha. La depuración F4 muestra el % de detección.
- **Mapa**: el puesto enemigo es ahora un recinto amurallado con tres entradas y sacos terreros (escenario de sigilo).
- ADR-0012. 16 pruebas nuevas (129 en total).

### Cambiado
- Los NPC sólo atacan si tienen línea de tiro; si no, se acercan a investigar en lugar de disparar contra un muro.
- Capturas con `--fixed-fps 60` para que la simulación no se adelante con render por software.

## [0.3.0-m3] — 2026-12-02
### Añadido
- **NPC** (`NpcAgent`): cuerpo humanoide con zonas de impacto, salud por zonas, arma con la misma balística que el
  jugador, locomoción directa con detección de atasco, agacharse tras cobertura, recarga, muerte.
- **Identidad y personalidad** (`NpcIdentity`): facción, rol, agresividad, cautela, disciplina, lealtad, experiencia
  (→ tiempo de reacción y puntería) y relaciones. 7 identidades: 4 milicianos Dorrak y 3 compañeros Horizon (para M5).
- **Facciones** ficticias Horizon, Dorrak, Sable y civiles con tabla hostil/neutral/aliado.
- **Estímulos y memoria**: los NPC sólo saben lo que reciben (daño, radio de aliados a ≤45 m, aliado caído); los
  contactos pierden certeza con el tiempo y se olvidan.
- **Estado emocional**: estrés y moral que afectan a puntería y decisiones.
- **Cerebro Utility AI** con histéresis y conductas por fases: patrullar, vigilar, investigar, cubrirse, atacar, huir.
- **Búsqueda de cobertura** por muestreo con comprobación de línea de fuego.
- **El jugador recibe impactos por zonas** (cabeza/torso/piernas según altura).
- **Mapa**: puesto enemigo con 4 NPC y 2 rutas de patrulla. **F4** / `--ai-debug`: depuración de IA sobre cada NPC.
- ADR-0011 (estructura del NPC). 18 pruebas nuevas (113 en total).

### Cambiado
- Las dianas usan el mismo `HumanoidBody` que los NPC. Capa de colisión 4 = cuerpos de NPC.

## [0.2.0-m2] — 2026-12-02
### Añadido
- **Armas**: AR-K7 Kestrel (fusil de asalto), CX-11 Lince (carabina, ráfaga de 3) y DMR-30 Halcón (tirador designado
  con mira ×3), definidas en `resources/weapons/*.tres`. Calibres ficticios K5 y K7.
- **Balística** por segmentos: caída, arrastre, pérdida de daño con la distancia, penetración de madera/chapa.
- **Disparo**: modos semi/ráfaga/auto, dispersión por postura/movimiento/bloom, retroceso con recuperación parcial,
  apuntado con zoom y sensibilidad reducida, balanceo del cañón por respiración y heridas, sin disparar corriendo.
- **Recarga** con cargadores individuales (táctica 30+1 que guarda el parcial, en vacío más lenta), comprobar cargador.
- **Salud**: zonas (cabeza/torso/brazos/piernas), sangrado, vendaje, cojera, brazo herido, daño por caída, muerte.
- **Interacción** (F): puertas con bisagra, cajas de munición, armeros. **Inventario** con peso que afecta al movimiento.
- **Arma en primera persona** procedural con fogonazo, animación de recarga y retracción ante paredes; mira telescópica.
- **Audio** espacial con sonidos sintetizados propios (disparos, mecánica, pasos, impactos, puerta, vendaje).
- **HUD**: arma/modo/cargadores, mensajes, indicación de interacción, estado de heridas, viñeta de daño, pantalla de muerte.
- **Mapa**: galería de tiro 25–200 m, muros de penetración, armería junto al spawn, puertas en el edificio, 18 dianas.
- ADR-0010 (combate). 47 pruebas nuevas (95 en total).

### Corregido
- El runner de pruebas detectaba recursos retenidos al salir: los reproductores de audio se detienen al salir del árbol.

## [0.1.0-m1] — 2026-12-02
### Añadido
- **M0**: proyecto Godot 4.5.1 (Forward+, Jolt, 1080p), estructura de carpetas, CLAUDE.md, AGENTS.md, 10 definiciones de
  subagentes (`.claude/agents/`), documentos de diseño (juego, arquitectura, IA, misiones, arte), roadmap, tareas, plan de
  pruebas, licencias, ADR 0001–0009, CI en GitHub Actions.
- **M1 — Jugador**: controlador FPS con aceleración/inercia, trote/paso lento/carrera, posturas de pie/agachado/tumbado con
  comprobación de espacio y transición suave, salto con coste de estamina, inclinación Q/E limitada por paredes,
  límites de pitch por postura, balanceo de cámara, respiración por fatiga, FOV en carrera, golpe de aterrizaje,
  señales `footstep`/`landed`/`jumped`/`stance_changed`.
- **M1 — Estamina**: gasto por carrera y salto, agotamiento con umbral de recuperación, recuperación por postura,
  penalización por carga.
- **M1 — UI**: HUD minimal (brújula en cinta, estamina, postura, diagnóstico F3), menú principal, menú de pausa,
  panel de configuración (calidad, escala de render FSR, FOV, sensibilidad, invertir Y, pantalla completa, vsync, balanceo)
  con persistencia en `user://settings.cfg`.
- **M1 — Mundo**: campo de pruebas generado (pista de 100 m, rampas 15/30/45/60°, escalera, túneles de 1.4 m y 0.75 m,
  coberturas bajas/altas con dianas, edificio de dos plantas con escalera interior, contenedores, campo de 160 objetos),
  material greybox con cuadrícula métrica, cielo procedural y presets de entorno.
- **M1 — Herramientas**: benchmark (`--benchmark`, `tools/benchmark.sh`), capturas (`--screenshot`, `--view`),
  runner de pruebas headless con 48 pruebas.
