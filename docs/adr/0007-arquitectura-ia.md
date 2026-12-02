# ADR-0007: IA de NPC = Utility AI (decisión) + HFSM (ejecución) + componentes

- Estado: Aceptado como dirección de diseño (2026-12-02); implementación en M3–M5

## Contexto
La IA es el pilar #2. Se evaluaron Behavior Trees, HFSM y Utility AI (detalle en NPC_AI_DESIGN.md §2).

## Decisión
- **Utility AI** elige conducta con histéresis, considerando percepción/memoria, estado físico/emocional, personalidad,
  órdenes y relaciones.
- **HFSM** pequeña por conducta para ejecutar fases.
- **Componentes** reutilizables por NPC: identidad, percepción visual/auditiva, memoria, estado físico, emocional,
  locomoción (NavigationAgent3D + MovementConfig), cobertura, comunicación, relaciones de facción.
- Sin LLM en lógica. Interfaz `DialogueProvider` opcional sólo para texto.

## Consecuencias
- Requiere herramientas de depuración (overlay de utilidades por NPC) desde M3.
- El tuning vivirá en `Resource` por arquetipo/personalidad.
