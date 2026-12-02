# ADR-0002: Renderer Forward+ por defecto (provisional) y selección por benchmark

- Estado: **Provisional** — pendiente de benchmark en la GTX 1650 (2026-12-02)

## Contexto
El requisito pide elegir backend mediante pruebas de rendimiento y 60 FPS a 1080p en una GTX 1650 (Turing, 4 GB, Vulkan 1.3).
El entorno de desarrollo en la nube **no tiene GPU**: sólo render por software (llvmpipe/lavapipe), cuyas cifras no
sirven para decidir.

Opciones: Forward+ (Vulkan, todas las funciones: SSAO/SSIL/SDFGI/niebla volumétrica/FSR), Mobile (Vulkan, menos efectos,
más barato), Compatibility (OpenGL 3.3, el más limitado).

## Decisión
- **Forward+ por defecto** por calidad atmosférica (niebla volumétrica, SSAO) y FSR 1 para escalar en la GTX 1650.
- Presets Baja/Media/Alta/Ultra (`GameSettings.PRESETS`) para ajustar coste. SDFGI desactivado en todos (caro).
- Herramienta de decisión: `--benchmark` + `tools/benchmark.sh` (matriz renderer × preset, JSON por ejecución).
- Criterio de confirmación: Forward+ "Alta" ≥ 60 FPS medios y ≥ 45 FPS de 1 % bajo en el campo de pruebas; si no,
  bajar el preset por defecto a "Media"; si "Media" tampoco, evaluar Mobile.

## Validación realizada (sólo pipeline)
En la nube con lavapipe (sin GPU) se verificó que el benchmark ejecuta y escribe resultados con Forward+, Mobile y
Compatibility. Las cifras (≈8–19 FPS) **no son representativas** y no se usan para decidir.

## Consecuencias
- Hay que ejecutar `tools/benchmark.sh` en la máquina objetivo y actualizar este ADR (o sustituirlo).
- El campo de pruebas es ligero; repetir el benchmark con el mapa de M7.
