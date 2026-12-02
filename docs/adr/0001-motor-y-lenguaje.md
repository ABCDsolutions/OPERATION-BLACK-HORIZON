# ADR-0001: Godot 4.5.1 + GDScript

- Estado: Aceptado (2026-12-02)

## Contexto
Requisito del proyecto: Godot 4, GDScript, Linux (Ubuntu 24.04), offline. Hay que fijar una versión concreta para
reproducibilidad (CI, formatos `.tscn`, `.uid`).

## Decisión
Godot **4.5.1-stable** (build estándar, sin .NET), GDScript con tipado estático. La versión está fijada en la CI
(`GODOT_VERSION`) y en `config/features` de `project.godot`.

## Consecuencias
- Disponibles: Jolt integrado, `.uid` para scripts, `Input` con `screen_relative`, FSR 1.
- Actualizar de versión menor requiere: ADR nuevo, regenerar escenas generadas, suite completa y benchmark.
