# ADR-0009: Mapas greybox generados por código

- Estado: Aceptado (2026-12-02)

## Contexto
En un entorno sin editor visual (y para que las medidas sean revisables en diffs), el campo de pruebas se construye por script.

## Decisión
`tools/generate_test_range.gd` genera `scenes/maps/test_range.tscn` de forma determinista. La CI comprueba que el
`.tscn` commiteado coincide con la salida del generador. Rampas y escaleras usan cuñas (`PrismMesh` + colisión convexa)
sin labio en la base.

## Consecuencias
- No editar el `.tscn` a mano. Los mapas de producción (M7+) se harán en el editor/Blender; este enfoque es sólo para greybox
  y escenarios de prueba.
