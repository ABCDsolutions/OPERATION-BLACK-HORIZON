# Roadmap

Cada hito termina con un **build ejecutable**, pruebas en verde y documentación actualizada.

| Hito | Contenido | Resultado ejecutable | Estado |
|---|---|---|---|
| **M0** | Diseño y arquitectura: documentos, ADR, roles, estructura, CI | Proyecto Godot que abre | ✅ Hecho (2026-12-02) |
| **M1** | Controlador FPS (inercia, posturas, estamina, inclinación, salto), HUD con brújula, menús, ajustes gráficos, campo de pruebas, benchmark | Campo de pruebas jugable | ✅ Hecho en código y pruebas automáticas; ⏳ validación manual y benchmark en GTX 1650 pendientes |
| **M2** | Armamento (3 armas ficticias por datos), balística con caída y penetración, retroceso, recarga, interacción, salud y heridas, inventario/peso, sonido espacial provisional | Galería de tiro con dianas que reciben daño | ✅ Hecho en código y pruebas automáticas (2026-12-02); ⏳ prueba manual pendiente |
| M3 | Arquitectura base de NPC: agente, identidad, personalidad, estado físico/emocional, Utility+HFSM, facciones | NPC que patrullan y reaccionan a estímulos simulados | ✅ Hecho en código y pruebas automáticas (2026-12-02); ⏳ prueba manual pendiente |
| M4 | Percepción (vista/oído/memoria) y navegación (NavMesh, coberturas) | Escenario de sigilo: NPC que te detectan de forma creíble | ✅ Hecho en código y pruebas automáticas (2026-12-02); ⏳ prueba manual pendiente |
| M5 | Escuadrón aliado, comunicaciones, menú radial de órdenes | Tiroteo con 3 compañeros autónomos | ✅ Hecho en código y pruebas automáticas (2026-12-02); ⏳ prueba manual pendiente |
| M6 | MissionManager, misiones como recursos, semillas, informe | Misión corta de prueba en el campo | ✅ Hecho en código y pruebas automáticas (2026-12-02); ⏳ prueba manual pendiente |
| M7 | Primera operación completa (vertical slice: mapa 400×400 m, 3 compañeros, 12 enemigos, 5 civiles) | **Vertical slice jugable** | Hecho en código (sin prueba manual) |
| M8 | Base de operaciones (briefing, equipamiento, estado del escuadrón) | Bucle base → misión → base | Hecho en código (sin prueba manual) |
| M9 | Eventos dinámicos, clima, ciclo día/noche, variaciones procedurales | Operación rejugable con variaciones | Hecho en código (sin prueba manual) |
| M10 | Campaña, progresión persistente, guardado/carga | Campaña corta con guardado | Hecho en código (sin prueba manual) |
| M11 | Dirección artística y sonido (assets, audio espacial, animaciones) | Build "bonito" | Parcial: texturas y audio propios generados (sin CC0 externos ni animaciones) |
| M12 | Optimización y exportación (Linux primero) | Build distribuible | Hecho en código: exportación Linux probada en la nube; rendimiento real sin medir |

## Riesgos principales
1. **IA** (pilar #2) es el mayor riesgo de calidad → prototipar percepción pronto (M4) con escenarios de prueba.
2. **Rendimiento con vegetación + 20 NPC** en GTX 1650 → presupuestos desde M7 y benchmark en cada hito.
3. **Animación** sin animadores → empezar con animación procedural de armas y paquetes CC0 de locomoción.
4. **Alcance**: la vertical slice M7 es la prioridad; nada de M8+ antes de que sea divertida en prueba manual.
