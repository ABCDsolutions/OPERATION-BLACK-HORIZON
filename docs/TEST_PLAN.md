# Plan de pruebas

## 1. Tipos de verificación
| Tipo | Qué es | Cómo se ejecuta |
|---|---|---|
| **Automatizada – unitaria** | Lógica pura sin escena | `tools/run_tests.sh` |
| **Automatizada – integración** | Escenas reales + física Jolt en headless, entrada simulada vía `PlayerIntent` | `tools/run_tests.sh` |
| **Estática** | Parseo/carga de todos los scripts y escenas, log sin `SCRIPT ERROR`/`ERROR:` | `tools/run_tests.sh` (falla si aparecen) |
| **Generación determinista** | El mapa generado coincide con el commiteado | CI (`git diff --exit-code`) |
| **Visual (software)** | Capturas con `--screenshot` bajo Xvfb + llvmpipe | Manual/CI opcional; no mide rendimiento |
| **Rendimiento** | `--benchmark` / `tools/benchmark.sh` | **Sólo en la máquina objetivo** |
| **Manual** | Sensaciones, diversión, legibilidad | Usuario, checklist §3 |

## 2. Cobertura automatizada actual (M12) — 189 pruebas
- `test_movement_math` (5): aceleración gradual, alcanzar objetivo, frenado, inversión, conservar velocidad vertical.
- `test_movement_config` (7): orden de velocidades, carrera sólo de pie, multiplicadores direccionales, penalización por carga, altura de ojos, ruido de pasos, recurso por defecto.
- `test_stamina` (7): gasto, agotamiento y recuperación (tiempo esperado), retardo, regeneración por postura y movimiento, coste de salto, multiplicador.
- `test_compass` (4): rumbos cardinales, nombres, demora entre puntos, nodo rotado.
- `test_settings_and_input` (7): acciones registradas, presets coherentes, guardar/cargar, aplicación al viewport, resumen de benchmark, parseo de argumentos.
- `test_player_movement` (12, física): aparece en el suelo, inercia al arrancar/parar, carrera más rápida y gasta, no correr hacia atrás, agacharse baja cápsula/ojos, no levantarse bajo techo de 1.4 m, tumbado bajo hueco de 0.75 m, salto y aterrizaje, saltar agachado = levantarse, pasos y su ruido, inclinación limitada por pared, límites de pitch.
- `test_scenes` (6): todas las escenas cargan e instancian, estructura del campo de pruebas (18 dianas, 4 NPC hostiles, 2 patrullan), rampas 15/30/45° subibles y 60° no, escalera exterior, planta superior del edificio, menú principal.
- `test_weapon_state` (12): munición inicial y recámara, cadencia automática = rpm, semi, ráfaga de 3, clic en vacío, recarga táctica 30+1 guardando el parcial, recarga en vacío más lenta, recarga denegada, no disparar recargando/corriendo, ciclo de modos, estimación del cargador, diferencias entre armas.
- `test_inventory` (6): cargador más lleno, vacíos descartados, sin cargadores, peso, reabastecer, vendas.
- `test_health` (8): multiplicadores por zona, disparo a la cabeza letal, dos al torso no, sangrado mortal sin tratar, vendaje, lesiones de pierna/brazo, daño por caída, reinicio.
- `test_ballistics` (5): caída sin arrastre ≈ ½gt², arrastre, caída de daño con mínimo, dispersión dentro del cono, material por metadato.
- `test_combat` (16, física): equipo inicial y carga, disparo apuntado al torso, disparo a la cabeza derriba, automático gasta munición y sube el retroceso con recuperación parcial, recarga por intención, no disparar corriendo, apuntar hace zoom y ralentiza, penetración madera sí/hormigón no, caída de bala a 300 m, DMR más letal, puerta, armero y caja, sangrado + vendaje, pierna herida ralentiza, caída de 8 m hiere pero no mata, muerte desactiva al jugador.

- `test_ai_core` (7): tabla de facciones simétrica, memoria con certeza que decae y olvida, estado emocional, histéresis del cerebro, identidades (experiencia → reacción/puntería), relaciones.
- `test_perception` (12, física): ve al jugador al descubierto (no al instante, confirmado <4 s a 25 m), un muro bloquea la vista, no ve a su espalda, tumbado a 70 m mucho más difícil que de pie, oye correr a 20 m pero no el paso lento, los pasos reales del jugador llegan al NPC, un muro amortigua los pasos, oye un disparo a 150 m e investiga, una bala cercana suprime (y a 19 m no), busca en la última posición conocida sin saber la nueva, un cadáver aliado es sospechoso, navega rodeando un muro.
- `test_perception_model` (2): factores de la ganancia de detección (distancia, postura, movimiento, periferia, espalda, alcance, alerta, experiencia), modelo de oído.
- `test_ai_core` incluye además: la memoria conserva un avistamiento reciente frente a una pista vaga.
- `test_scenes` incluye además: el puesto no detecta al jugador en el spawn en 12 s y sus NPC usan la malla de navegación.
- `test_squad` (10, física): adopción de miembros, seguir al jefe en formación, mantener posición, mover a un punto (y agacharse), cubrirse aunque la orden sea seguir, reglas de enfrentamiento (no disparar / devolver fuego sólo tras ser atacados / avisan el contacto), nunca disparan a través del jefe, la sanitaria cura al jugador, un miembro se venda solo, aviso de baja.
- `test_squad_logic` (4): huecos de cuña, columna y línea; rotación al marco del jefe; selección del menú radial.
- `test_mission_state` (6): dependencias, sigilo ligado a otro objetivo, fallo secundario/principal, objetivos ocultos e informe, anclas requeridas.
- `test_mission` (7, mapa real): la misión arranca con todas las anclas, recorrido completo con éxito e informe, misma semilla → mismos refuerzos (otra semilla varía), la detección falla sólo el objetivo de sigilo, la muerte del jugador y las bajas fallan la misión, el campo libre no arranca misión.
- `test_valley` (5, mapa real): 12 hostiles, 5 civiles desarmados, 3 compañeros, refugios, anclas y navmesh; nadie detecta a la escuadra en la inserción en 10 s; un disparo lejano no asusta y uno cercano lleva al civil a un refugio que no está hacia el tirador; dos civiles muertos fallan la misión; recorrido completo (granero oculto hasta la radio, llega la fuerza de reacción, extracción con éxito).
- `test_base_logic` (7): peso y límites del equipo, estados de la escuadra (herido descansa una operación, caído no vuelve), ida y vuelta a diccionario, archivo de informes con relevo y autoguardado, reservas hasta agotarse, desbloqueo de la campaña, guardado JSON de ida y vuelta (versión futura rechazada, campos ausentes por defecto).
- `test_operations_base` (5): la base lista operaciones y armas y edita el equipo; desplegar aplica arma/cargadores/vendas y deja en la base a los caídos; el informe archiva bajas y heridos una sola vez, trae relevos, guarda y se recarga desde disco; una operación bloqueada no se despliega y un relevo aparece junto al jefe; la misión rápida ignora la base.
- `test_conditions` (4): luz según la hora, efectos del clima, elección por semilla, luz y niebla en el modelo de vista.
- `test_world_conditions` (5, física/mapa real): de noche tardan mucho más en verte y con linterna como de día; la niebla oculta a 95 m; la lluvia tapa los pasos que con buen tiempo se oyen; la semilla fija condiciones, variantes y eventos (12 milicianos en todas las variantes) y otras semillas varían; el evento de niebla y la patrulla errante.
- `test_audio_art` (5): disparo lejano y amortiguado por muros, ambiente según hora/clima (bucles), buses de audio, texturas repetibles, todos los assets registrados.
- `test_valley` incluye además: reverberación interior en todas las casas y casco en soldados (no en civiles).
- `test_npc` (11, física): el NPC se construye solo, patrulla su ruta, no es omnisciente (ignora al jugador sin estímulos), recibir un disparo revela al tirador y avisa a aliados cercanos pero no lejanos, ataca y hiere al jugador, se cubre tras un muro, huye con la moral rota, la muerte de un aliado baja la moral, recarga al vaciar, una fuente neutral no es amenaza, zonas del jugador por altura.

## 3. Pruebas manuales pendientes (M1) — requieren al usuario
| # | Prueba | Criterio |
|---|---|---|
| M1-01 | Arrancar en Ubuntu 24.04 + GTX 1650 (`godot --path .`) | Menú visible, sin errores en terminal |
| M1-02 | Benchmark matriz (`tools/benchmark.sh`) | Registrar FPS medio/1 % bajo por renderer y preset; objetivo ≥ 60 FPS medio y ≥ 45 FPS 1 % bajo en "Alta" Forward+ |
| M1-03 | Sensación de inercia | Arrancar/parar se siente con peso pero sin "patinar"; anotar ajustes deseados |
| M1-04 | Carrera 100 m (pista) | ~18 s a carrera sostenida + agotamiento perceptible; respiración visible en cámara |
| M1-05 | Posturas en túneles | Agachado pasa por 1.4 m, tumbado por 0.75 m, no se puede levantar dentro |
| M1-06 | Inclinación en esquinas de coberturas | La cámara no atraviesa paredes |
| M1-07 | Edificio y escaleras | Se sube sin atascos; puertas transitables |
| M1-08 | Ajustes | Cambiar preset/FOV/sensibilidad, reiniciar el juego y comprobar que persisten |
| M1-09 | Mareo/comodidad | Balanceo de cámara tolerable; desactivarlo funciona |
| M1-10 | Monitor >60 Hz (si aplica) | Notar si hay tirones (física 60 Hz sin interpolación) |

## 4. Pruebas manuales pendientes (M2) — requieren al usuario
| # | Prueba | Criterio |
|---|---|---|
| M2-01 | Galería de tiro con las 3 armas (armeros junto al spawn y en la galería) | Cada arma se siente distinta (cadencia, retroceso, zoom) |
| M2-02 | Disparar a 100–200 m con la DMR usando las marcas de la mira | La caída es apreciable y compensable |
| M2-03 | Retroceso en automático | Controlable tirando del ratón; no "salta" la cámara |
| M2-04 | Recarga táctica vs. en vacío, T para comprobar | Tiempos y sonidos coherentes; el cargador parcial no se pierde |
| M2-05 | Muros de madera y hormigón a 15 m | La diana tras la madera recibe impacto; tras el hormigón no |
| M2-06 | Puertas del edificio | Se abren alejándose de ti; no atrapan al jugador |
| M2-07 | Pegarse a una pared con el arma | El arma se retrae, no atraviesa la pared |
| M2-08 | Sonido (auriculares) | Disparos, pasos y casquillos se oyen con dirección; volumen razonable |
| M2-09 | Caer desde la azotea del edificio (~6 m) | Daño en piernas, cojera, sangrado → vendar con H |
| M2-10 | ¿Es divertido disparar? | Opinión del usuario: anotar qué falta (sacudida, sonido, impacto visual…) |

## 5. Pruebas manuales pendientes (M3) — requieren al usuario
| # | Prueba | Criterio |
|---|---|---|
| M3-01 | Ir al puesto enemigo (~100 m al norte-noreste del spawn, cartel "PUESTO ENEMIGO") con F4 activado | Etiquetas legibles; dos NPC patrullan, dos vigilan |
| M3-02 | Disparar a un NPC desde 40–60 m tras una cobertura | Se cubre, avisa a los demás, devuelven fuego hacia tu posición aproximada |
| M3-03 | Moverse tras disparar y esperar | Investigan la posición antigua y acaban olvidándote si no vuelves a disparar |
| M3-04 | Recibir fuego enemigo | Daño creíble por zona; no te matan al instante ni fallan siempre |
| M3-05 | Abatir a varios | Los supervivientes se estresan; alguno puede huir |
| M3-06 | Rendimiento con los 4 NPC en combate (F3) | Sin caídas apreciables en la GTX 1650 |
| M3-07 | ¿Es interesante el combate contra la IA? | Opinión del usuario: demasiado fácil/difícil, qué se siente falso |

## 6. Pruebas manuales pendientes (M4) — requieren al usuario
| # | Prueba | Criterio |
|---|---|---|
| M4-01 | Acercarse al puesto agachado/tumbado por la entrada oeste con F4 | La detección sube despacio; tumbado y quieto cuesta mucho que te vean |
| M4-02 | Correr junto al muro exterior | Te oyen y vienen a mirar, pero no saben exactamente dónde estás |
| M4-03 | Disparar desde lejos y cambiar de posición | Investigan la posición antigua, revisan alrededor y desisten |
| M4-04 | Observar desde la escalera exterior (asoma la cabeza sobre el muro) | Pueden verte si te quedas mucho tiempo |
| M4-05 | Patrullas y búsquedas | Rodean contenedores y muros sin atascarse |
| M4-06 | ¿Es justo el sigilo? | Opinión del usuario: detección demasiado rápida o lenta, qué se siente injusto |

## 7. Pruebas manuales pendientes (M5) — requieren al usuario
| # | Prueba | Criterio |
|---|---|---|
| M5-01 | Moverse por el mapa con la escuadra en cuña, columna y línea | Te siguen sin estorbar ni bloquear puertas/pasillos |
| M5-02 | Menú radial (V) | Se abre, la cámara no se mueve, la opción elegida se entiende |
| M5-03 | "Mover a" hacia un punto y "Mantener" | Van y se quedan agachados vigilando |
| M5-04 | Asalto al puesto enemigo con la escuadra | Avisan contactos, devuelven fuego, se cubren; no te disparan a ti |
| M5-05 | Reglas "No disparar" durante una aproximación sigilosa | No delatan la posición |
| M5-06 | Pedir sanitario herido | Okafor llega y cura; el tiempo de espera se siente razonable |
| M5-07 | ¿Ayudan o estorban? | Opinión del usuario |

## 8. Pruebas manuales pendientes (M6) — requieren al usuario
| # | Prueba | Criterio |
|---|---|---|
| M6-01 | Menú → "Misión: Ejercicio Cerrojo" | Briefing legible, Intro empieza, objetivos visibles arriba a la izquierda |
| M6-02 | Seguir el marcador azul de la brújula | Lleva al objetivo activo |
| M6-03 | Completar la misión | Mensajes de radio en los momentos correctos, llegan refuerzos, informe correcto |
| M6-04 | "R" en el informe | Repite con la misma semilla (mismos refuerzos) |
| M6-05 | ¿Tiene ritmo la misión? | Opinión del usuario |

## 9. Pruebas manuales pendientes (M7) — requieren al usuario
| # | Prueba | Criterio |
|---|---|---|
| M7-01 | Menú → "Operación Valle Seco" | Briefing, inserción al sur, la escuadra sigue |
| M7-02 | Subir a la loma sin ser visto | Se ve la aldea; el objetivo de sigilo se cumple si nadie te detecta |
| M7-03 | Combate en la aldea | Los civiles corren a refugiarse y se agachan; la milicia usa las casas y muros |
| M7-04 | Torre de la colina noroeste | El tirador es una amenaza real desde el oeste pero evitable |
| M7-05 | Radio → granero → refuerzos → extracción | Mensajes en orden; los refuerzos llegan por el norte |
| M7-06 | Rendimiento en el valle | `MAP=valley tools/benchmark.sh` en la GTX 1650; ≥60 FPS en Alta como objetivo |
| M7-07 | ¿Es divertida la operación? ¿dura 15–30 min? | Opinión del usuario |

## 10. Pruebas manuales pendientes (M8) — requieren al usuario
| # | Prueba | Criterio |
|---|---|---|
| M8-01 | Menú → Base de operaciones | Se lee bien, los botones responden con ratón y teclado |
| M8-02 | Cambiar arma/cargadores/vendas y desplegar | En la operación llevas exactamente eso; con mucho peso se nota |
| M8-03 | Perder a un compañero y volver | Aparece como caído y no despliega en la siguiente |
| M8-04 | ¿Da ganas de cuidar a la escuadra? | Opinión del usuario |

## 11. Pruebas manuales pendientes (M9) — requieren al usuario
| # | Prueba | Criterio |
|---|---|---|
| M9-01 | Valle Seco con varias semillas | Se nota la diferencia de hora, clima y posiciones |
| M9-02 | De noche sin y con linterna (L) | Sin ella se puede infiltrar; con ella te ven pronto |
| M9-03 | Niebla y lluvia | Legibles en la GTX 1650; la lluvia no hunde el rendimiento |
| M9-04 | ¿Merece la pena repetir la operación? | Opinión del usuario |

## 12. Pruebas manuales pendientes (M10) — requieren al usuario
| # | Prueba | Criterio |
|---|---|---|
| M10-01 | Nueva campaña → Ejercicio Cerrojo → informe → base | Valle Seco se desbloquea; el registro lo muestra |
| M10-02 | Cerrar el juego y "Continuar campaña" | Se recupera escuadra, equipo y progreso |
| M10-03 | Perder un compañero | Llega un relevo y despliega contigo |
| M10-04 | "Nueva campaña" con partida guardada | Pide confirmación con un segundo clic |

## 13. Pruebas manuales pendientes (M11) — requieren al usuario
| # | Prueba | Criterio |
|---|---|---|
| M11-01 | Escuchar disparos cerca, lejos y tras un muro | Se distinguen; el lejano no suena a petardo |
| M11-02 | Disparar dentro de una casa | Se nota la sala |
| M11-03 | Ambiente de día, de noche y con lluvia | Bucles sin cortes audibles; volumen razonable |
| M11-04 | Texturas del valle en la GTX 1650 | Sin repetición molesta ni parpadeo a distancia |
| M11-05 | Disparos CC0 (0.12.1) del K7, CX11 y DMR30, cerca y a más de 150 m | Suenan a disparo real; el eco del DMR no molesta; volumen parecido entre armas |
| M11-06 | Pasos en tierra, andando y corriendo | No se oye un roce o clic extraño al final de cada paso |
| M11-07 | Ambientes CC0: día (pájaros+viento), noche (grillos), lluvia | Sin voces ni ruidos urbanos de fondo; el bucle no se nota |
| M11-08 | Rendimiento con texturas 1K + rugosidad en la GTX 1650 (`MAP=valley tools/benchmark.sh`) | Sin pérdida apreciable frente a M12 |

## 14. Pruebas manuales pendientes (M12) — requieren al usuario
| # | Prueba | Criterio |
|---|---|---|
| M12-01 | `tools/export_linux.sh` y abrir `build/linux/OperationBlackHorizon.x86_64` | Arranca, menú, campaña y valle sin errores |
| M12-02 | `tools/benchmark.sh` y `MAP=valley tools/benchmark.sh` en la GTX 1650 | ≥60 FPS de media en Alta en el valle (objetivo); decide ADR-0002 |
| M12-03 | Cambiar de preset en el valle | La vegetación aparece con fundido, sin saltos molestos |
| M12-04 | Activar "Interpolación de física" en un monitor >60 Hz | Cámara y armas más suaves, sin temblores |

## 14b. Pruebas manuales pendientes (reconstrucción visual) — requieren al usuario
| # | Prueba | Criterio |
|---|---|---|
| OV-01 | `godot --path . -- --map=slice` y recorrer la zona | El usuario aprueba el aspecto (terreno, casas, vegetación, luz) |
| OV-02 | Mirar al aliado, al centinela y al civil moverse | Andan, corren y se agachan sin deslizarse ni posturas raras |
| OV-03 | Arma en primera persona: reposo, apuntar, recargar, correr, pegarse a un muro | Brazos coherentes, sin atravesar paredes, mira alineada |
| OV-04 | HUD a 1920×1080 | Legible sobre cielo y suelo |
| OV-05 | `MAP=slice tools/benchmark.sh` en la GTX 1650 | ≥60 FPS de media en Alta |
| OV-06 | Con el audio silenciado, observar un tiro propio y otro de un NPC a plena luz | Se aprecia el impulso de cada arma, el destello y la vuelta a la postura previa |
| OV-07 | Seguir al civil y al aliado de cerca al cambiar de postura | Camiseta y cinturón se solapan, el guante cubre la muñeca y el fusil acompaña las manos al agacharse |
| OV-09 | Entrar solo en la zona y combatir contra los 8 milicianos | Se ve la sangre al acertar a 20–40 m, la recarga se ve, el arma parece metal, los objetos caen y se rompen sin flotar, sin huecos en tobillos |
| OV-08 | Disparar a paredes, barriles, cajas y cántaros, abatir al centinela y dejarse herir | Agujeros y polvo creíbles, los props se rompen, sangre y heridas visibles sin exagerar, el HUD se lee sin texto y la viñeta no tapa el centro |

## 15. Regresión
Cada PR: CI completa. Antes de cerrar hito: suite + capturas + benchmark en máquina objetivo + checklist manual del hito.

## 16. Capturas de referencia (render por software)
`docs/screenshots/m1_*.jpg`, `m2_*.jpg`, `m3_*.jpg`, `m4_*.jpg`, `m5_*.jpg`, `m6_*.jpg`, `m7_*.jpg`, `m8_*.jpg`, `m9_*.jpg`, `m10_*.jpg` y `m11_*.jpg` — tomadas con `--screenshot` bajo Xvfb + lavapipe (Forward+, preset Alta). Sirven para revisar
composición/HUD, **no** representan la calidad ni el rendimiento en GPU real.
