# Dirección artística

## 1. Objetivo
Estética **militar contemporánea semirrealista**, sobria, nunca caricaturesca. Paleta terrosa y desaturada (oliva,
ocre, gris piedra, verde seco), con acentos de color sólo para información (objetivos, amenazas).

## 2. Pilares
- **Iluminación atmosférica**: sol bajo, niebla de distancia, niebla volumétrica en presets altos, cielos con nubes,
  ciclo día/noche (M9/M11). Tonemapping fílmico (hoy) → evaluar AgX.
- **Materiales PBR** coherentes (albedo sin luz horneada, roughness realista). Texel density objetivo: 512 px/m en props
  cercanos, 256 px/m en arquitectura.
- **Vegetación optimizada**: MultiMesh, LOD/impostores, viento por shader; densidad escalable por preset.
- **Arquitectura creíble**: construcciones rurales de piedra/hormigón con escala real (puertas 1.0×2.1 m, alturas de
  planta 3 m), interiores jugables.
- **Audio ambiental** (M11): capas de viento, fauna, lejanía de combate; audio espacial con oclusión.
- **UI minimalista**: tipografía sobria, sin marcos recargados; información diegética cuando sea posible.
- **Animaciones naturales** (M2/M11): armas con inercia y balanceo; NPC con locomoción mezclada.

## 3. Estado actual (M1)
- Greybox con material de cuadrícula métrica propio (`assets/materials/prototype_grid.gdshader`): líneas cada 1 m y 10 m
  para leer distancias. **Es temporal**.
- Cielo procedural, sol con sombras, SSAO/glow/niebla según preset.
- Armas en primera persona procedurales (cajas/cilindros con material PBR simple), dianas humanoides greybox.
- Sonidos provisionales sintetizados por código (`tools/generate_sfx.py`); audio 3D sin oclusión.
- Sin assets externos todavía.

## 3b. Estado actual (M11)
- Texturas propias generadas (`tools/generate_textures.py`): suelo, enlucido, piedra, hormigón, madera, corteza, hojas,
  con normales; proyección triplanar en el valle. El campo de pruebas conserva la cuadrícula métrica.
- Soldados con casco, chaleco y mochila; civiles sin equipo. Sin modelos ni esqueletos todavía.
- Audio: ambientes en bucle, disparo lejano, radio; buses con reverberación exterior e interior y oclusión por muros.
- Las librerías CC0 externas no son accesibles desde el entorno en la nube (red bloqueada).

## 4. Fuentes de assets permitidas
Poly Haven (CC0), ambientCG (CC0), Kenney (CC0), OpenGameArt (filtrar CC0/CC-BY/CC-BY-SA, revisar cada asset),
Godot Asset Library (MIT u otras compatibles), Sketchfab (sólo CC0/CC-BY, comprobar que no sean ripeos de juegos).
Cada asset se registra en `docs/ASSET_LICENSES.md` antes del commit. Prohibido: assets extraídos de juegos comerciales,
marcas reales, uniformes/insignias reales identificables.

## 5. Presupuestos (GTX 1650, 1080p, 60 FPS)
| Recurso | Presupuesto inicial |
|---|---|
| Draw calls visibles | < 2 500 |
| Triángulos visibles | < 3 M |
| Luces con sombra dinámicas | Sol + ≤ 4 omni/spot cercanas |
| VRAM texturas | < 2.5 GB (texturas comprimidas VRAM, mipmaps) |
| NPC visibles con esqueleto | ≤ 20 |
