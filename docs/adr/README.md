# Registro de decisiones de arquitectura (ADR)

| ADR | Título | Estado |
|---|---|---|
| [0001](0001-motor-y-lenguaje.md) | Godot 4.5.1 + GDScript | Aceptado |
| [0002](0002-renderer.md) | Renderer Forward+ por defecto y selección por benchmark | **Provisional** |
| [0003](0003-fisica-jolt.md) | Jolt Physics | Aceptado |
| [0004](0004-estructura-y-comunicacion.md) | Estructura, autoloads mínimos, señales | Aceptado |
| [0005](0005-entrada-por-intenciones.md) | Controlador por intenciones | Aceptado |
| [0006](0006-estrategia-de-pruebas.md) | Runner de pruebas propio | Aceptado |
| [0007](0007-arquitectura-ia.md) | IA: Utility AI + HFSM + componentes | Aceptado (diseño) |
| [0008](0008-misiones-como-datos.md) | Misiones como datos con semillas | Aceptado (diseño) |
| [0009](0009-mapas-generados.md) | Mapas greybox generados por código | Aceptado |
| [0010](0010-combate.md) | Combate: balística por segmentos, armas como datos, salud por zonas | Aceptado |
| [0011](0011-estructura-npc.md) | Estructura del NPC: agente autoconstruido, estímulos como única fuente de conocimiento | Aceptado |
| [0012](0012-percepcion-y-navegacion.md) | Percepción (vista gradual, oído por escena) y navegación con malla horneada | Aceptado |
| [0013](0013-escuadron-y-ordenes.md) | Escuadrón del jugador: órdenes como conductas puntuadas, disciplina de fuego | Aceptado |
| [0014](0014-sistema-de-misiones.md) | Misiones: estado puro, MissionManager en el mapa, anclas, semilla e informe | Aceptado |
| [0015](0015-vertical-slice-y-civiles.md) | Mapa de la vertical slice sobre `map_builder.gd` y civiles con pánico | Aceptado |
| [0016](0016-base-de-operaciones.md) | Base de operaciones: `Loadout`, `Roster` puro y `BaseSession` estática sin autoload | Aceptado |
| [0017](0017-condiciones-y-variaciones.md) | Hora y clima (`Conditions`) que afectan a la percepción; variantes y eventos por semilla | Aceptado |
| [0018](0018-campana-y-guardado.md) | Campaña en orden, guardado JSON versionado con autoguardado, reservas de la escuadra | Aceptado |
| [0019](0019-arte-y-audio-propios.md) | Texturas y audio propios generados, materiales triplanares, audio espacial con buses y oclusión | Aceptado |
| [0020](0020-exportacion-y-rendimiento.md) | Exportación Linux con prueba de humo, distancias de vista/vegetación por preset, vegetación por celdas, interpolación opcional | Aceptado |
| [0021](0021-assets-cc0-externos.md) | Texturas ambientCG y grabaciones CC0 (disparos, pasos, ambientes) con registro y script reproducible | Aceptado |
| [0022](0022-terreno-terrain3d.md) | Terreno con Terrain3D 1.1 parcheado (geoclipmaps, mezcla, instanciador, navegación) | Aceptado |
| [0023](0023-pipeline-de-arte-y-modelos.md) | Pipeline de arte con Blender por línea de comandos, NPC con esqueleto separados de la IA, arma con brazos | Aceptado |
| [0024](0024-efectos-de-combate-y-hud-grafico.md) | Impactos y sangre con calcomanías y partículas, heridas en los huesos, props rompibles, HUD gráfico | Aceptado |
| [0025](0025-props-sueltos-con-fisica.md) | Props sueltos con física (congelados hasta que se les dispara o pierden apoyo) y armas con materiales triplanar | Aceptado |

Plantilla: Contexto → Decisión → Consecuencias. Un ADR aceptado no se reescribe: se sustituye con uno nuevo.
