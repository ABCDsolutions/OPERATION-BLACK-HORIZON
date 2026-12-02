# ADR-0005: El controlador consume intenciones, no dispositivos

- Estado: Aceptado (2026-12-02)

## Contexto
Las pruebas de integración necesitan mover al jugador de forma determinista; en el futuro, demos, repeticiones o la IA
podrían reutilizar la locomoción.

## Decisión
`PlayerIntent` (RefCounted) contiene movimiento, carrera, inclinación y disparadores de un frame (salto, agacharse, tumbarse,
paso lento). `PlayerController` la rellena desde `Input` sólo si `input_enabled`; si no, la rellena quien lo controle.
La rotación con ratón se aplica con `look()`, también invocable desde código.

## Consecuencias
- Pruebas físicas sin simular eventos de teclado.
- Los NPC (M3) podrán reutilizar `MovementConfig` y el mismo patrón de intención para su locomoción.
