# ADR-0006: Runner de pruebas propio en vez de GUT/gdUnit4

- Estado: Aceptado (2026-12-02)

## Contexto
Se necesitan pruebas headless (unitarias + física) en CI y en local sin dependencias externas ni descargas.

## Decisión
`tests/run_tests.gd` (SceneTree) + `TestCase` (≈60 líneas): descubre `tests/unit|integration/test_*.gd`, ejecuta métodos
`test_*` (pueden ser corrutinas con `await`), `before_each`/`after_each`, código de salida ≠ 0 si falla.
`tools/run_tests.sh` además falla si el log contiene `SCRIPT ERROR`/`ERROR:`. Se ejecuta con `--fixed-fps 60` para que la
física sea determinista (1 paso por frame).

## Consecuencias
- Cero dependencias; fácil de leer. Sin informes JUnit ni dobles de prueba: si se necesitan, reevaluar gdUnit4 (MIT).
