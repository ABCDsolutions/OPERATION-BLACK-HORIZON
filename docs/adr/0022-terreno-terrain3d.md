# ADR-0022: Terreno con Terrain3D (parcheado) para la reconstrucción visual

- Estado: Aceptado (2026-12-03). Afecta a ADR-0009 (mapas generados): los mapas nuevos siguen saliendo de un script,
  pero el suelo ya no es una caja plana.

## Contexto
La auditoría visual (`docs/VISUAL_AUDIT.md`, A4/A9) señaló el terreno plano de un único material como uno de los
fallos críticos. Opciones evaluadas: malla de altura propia (`ArrayMesh` + `HeightMapShape3D`), HTerrain (Zylann)
y Terrain3D 1.1 (TokisanGames, MIT). Terrain3D trae geoclipmaps con LOD, colisión, mezcla de hasta 32 texturas con
mapa de control, instanciador de mallas (hierba y piedras como MultiMesh) y fuente de geometría para la malla de
navegación. Una malla propia exigiría construir LOD, mezcla y dispersión desde cero.

## Decisión
- **Terrain3D 1.1.0** compilado desde el código fuente con `scons` (sólo binarios Linux, `addons/terrain_3d/bin/`).
- **Parche propio** `addons/terrain_3d/obh_shader_bounds.patch`: acota los índices de `_region_map` y
  `_region_locations` en el sombreador. Sin él, el render por software (lavapipe) se cuelga al leer fuera del array;
  con GPU real no cambia nada visible. Si se actualiza el addon hay que volver a aplicarlo.
- El mapa se genera con `tools/generate_slice.gd`: altura y texturas por fórmula, `import_images()` (un píxel por
  vértice, 0,5 m), mapa de control codificado con `Terrain3DUtil`, hierba/arbustos/piedras con el instanciador y
  datos en `assets/terrain/slice/`. La colisión se configura **después** de inicializar los datos.
- La malla de navegación se hornea con `generate_nav_mesh_source_geometry()` más las caras de `map_builder`.

## Consecuencias
- Hoy sólo hay binarios Linux: exportar a Windows exige compilar el addon para Windows.
- La dispersión del instanciador vive en el `RenderingServer` (sin nodos), así que las pruebas no la ven en el árbol.
- Rendimiento del terreno en la GTX 1650 **sin medir** (el contenedor sólo tiene render por software).
