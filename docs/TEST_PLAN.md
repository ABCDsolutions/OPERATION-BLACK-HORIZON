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

## 2. Cobertura automatizada actual (M1) — 48 pruebas
- `test_movement_math` (5): aceleración gradual, alcanzar objetivo, frenado, inversión, conservar velocidad vertical.
- `test_movement_config` (7): orden de velocidades, carrera sólo de pie, multiplicadores direccionales, penalización por carga, altura de ojos, ruido de pasos, recurso por defecto.
- `test_stamina` (7): gasto, agotamiento y recuperación (tiempo esperado), retardo, regeneración por postura y movimiento, coste de salto, multiplicador.
- `test_compass` (4): rumbos cardinales, nombres, demora entre puntos, nodo rotado.
- `test_settings_and_input` (7): acciones registradas, presets coherentes, guardar/cargar, aplicación al viewport, resumen de benchmark, parseo de argumentos.
- `test_player_movement` (12, física): aparece en el suelo, inercia al arrancar/parar, carrera más rápida y gasta, no correr hacia atrás, agacharse baja cápsula/ojos, no levantarse bajo techo de 1.4 m, tumbado bajo hueco de 0.75 m, salto y aterrizaje, saltar agachado = levantarse, pasos y su ruido, inclinación limitada por pared, límites de pitch.
- `test_scenes` (6): todas las escenas cargan e instancian, estructura del campo de pruebas, rampas 15/30/45° subibles y 60° no, escalera exterior, planta superior del edificio, menú principal.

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

## 4. Regresión
Cada PR: CI completa. Antes de cerrar hito: suite + capturas + benchmark en máquina objetivo + checklist manual del hito.

## 5. Capturas de referencia (render por software, M1)
`docs/screenshots/m1_*.jpg` — tomadas con `--screenshot` bajo Xvfb + lavapipe (Forward+, preset Alta). Sirven para revisar
composición/HUD, **no** representan la calidad ni el rendimiento en GPU real.
