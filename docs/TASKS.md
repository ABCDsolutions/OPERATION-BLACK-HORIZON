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

## Pendiente inmediato (necesita al usuario, en la máquina objetivo)
- [ ] [Performance] Ejecutar `tools/benchmark.sh` en la GTX 1650 y registrar resultados en PROJECT_STATE.md → confirmar o cambiar ADR-0002
- [ ] [QA] Prueba manual de sensaciones de movimiento (ver TEST_PLAN.md §3) y ajustar `default_movement.tres`

## Siguiente: M2 — Armamento, interacción y salud
- [ ] [Architect] ADR de combate (hitscan vs proyectil, capas, daño por zonas)
- [ ] [Gameplay] `WeaponData` (Resource) + 3 armas ficticias configurables
- [ ] [Gameplay] Disparo hitscan con caída y penetración simple, retroceso, dispersión, apuntado (ADS), recarga por cargadores
- [ ] [Gameplay] Animación procedural de arma (balanceo, respiración ligada a `StaminaModel.breathing_intensity()`, retroceso)
- [ ] [Gameplay] `HealthComponent` con zonas, sangrado y curación; daño de caída usando `landed(impact_speed)`
- [ ] [Gameplay] Interacción (`Interactable`, tecla F) — puertas y cajas de munición
- [ ] [Gameplay] Inventario con peso → `MovementConfig.load_kg`
- [ ] [Level] Galería de tiro en el campo de pruebas con dianas que reaccionan
- [ ] [QA] Pruebas unitarias de balística/daño + integración de disparo contra dianas
- [ ] [Art] Sonidos CC0 de disparo/pasos (registrar licencias), audio espacial básico

## Deuda técnica conocida
- [ ] Colisión tumbado = cápsula vertical de 0.6 m (debería ser alargada) → revisar en M2/M4
- [ ] Escaleras con rampa de colisión invisible (no hay *step-up* en CharacterBody3D)
- [ ] Física a 60 Hz sin interpolación: posible micro-tirón en monitores >60 Hz → evaluar `physics_interpolation` (M12)
- [ ] Aviso interno de Jolt "job system exceeded the maximum number of jobs" aparece una vez por ejecución de la suite headless (4 núcleos, no en el juego normal) — no afecta a resultados; vigilar
- [ ] UI construida por código; migrar a escenas/tema cuando haya diseño visual definitivo (M11)
