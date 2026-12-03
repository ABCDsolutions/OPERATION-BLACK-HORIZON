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

## 3c. Reconstrucción visual (overhaul, 2026-12-03)
Tras la auditoría (`docs/VISUAL_AUDIT.md`) se rehace la presentación en una **zona de prueba de 60×60 m**
(`scenes/maps/slice.tscn`, `godot --path . -- --map=slice`) antes de tocar el resto de mapas:
- **Primitivas sólo como colisión o depuración.** Todo lo visible es glTF PBR (Poly Haven CC0, Quaternius CC0) o
  modelado por script en `tools/art/` con texturas Poly Haven.
- **Terreno** Terrain3D con valle, cunetas, camino en tierra y mezcla de 6 texturas (ADR-0022); hierba, arbustos y
  piedras dispersos con el instanciador.
- **Luz de día neutra**: cielo HDRI (Kloofendal, Poly Haven) con el sol recortado, sol 2,2 de energía casi blanco,
  tonemapping AgX, niebla ligera con perspectiva aérea. `WorldConditions` escala esos valores base por hora y clima.
- **Arquitectura**: dos casas (tejado a dos aguas de teja / azotea con pretil y toldo de chapa), marcos, alféizares,
  contraventanas, zócalo, interiores con mobiliario; pozo y muros de piedra seca.
- **Personajes** Quaternius con esqueleto, uniforme por facción y `AnimationTree` (ADR-0023); **brazos en primera
  persona** con reposo y recarga horneados por arma.
- **HUD**: paneles oscuros con borde de acento, texto 19–22 px con contorno, brújula neutra.
- Pendiente de aprobación visual del usuario antes de extender al valle y al campo de pruebas.

## 4. Fuentes de assets permitidas
Poly Haven (CC0), ambientCG (CC0), Kenney (CC0), OpenGameArt (filtrar CC0/CC-BY/CC-BY-SA, revisar cada asset),
Godot Asset Library (MIT u otras compatibles), Sketchfab (sólo CC0/CC-BY, comprobar que no sean ripeos de juegos).
Licencias admitidas: CC0 y CC-BY (con créditos). Cada asset se registra en `docs/ASSET_LICENSES.md` antes del commit. Prohibido: assets extraídos de juegos comerciales,
marcas reales, uniformes/insignias reales identificables.

## 5. Presupuestos (GTX 1650, 1080p, 60 FPS)
| Recurso | Presupuesto inicial |
|---|---|
| Draw calls visibles | < 2 500 |
| Triángulos visibles | < 3 M |
| Luces con sombra dinámicas | Sol + ≤ 4 omni/spot cercanas |
| VRAM texturas | < 2.5 GB (texturas comprimidas VRAM, mipmaps) |
| NPC visibles con esqueleto | ≤ 20 |
