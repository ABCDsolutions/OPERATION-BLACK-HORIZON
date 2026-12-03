# Auditoría visual (2026-12-03)

> Revisión pedida por el usuario tras revocar la aceptación visual de M11 y M12. Fuentes: las 4 capturas del usuario
> (`1_aldea_calle`, `2_desde_la_loma`, `3_casas_de_cerca`, `4_control_norte`), el código de `tools/map_builder.gd`,
> `tools/generate_valley.gd`, `scripts/combat/humanoid_body.gd`, `scripts/player/player_equipment.gd`,
> `scripts/ui/hud.gd` y las escenas de `scenes/`.
>
> Veredicto: **el juego se ve como un graybox texturizado**. Todo lo visible está construido con `BoxMesh`,
> `SphereMesh` y `CylinderMesh` generados por código; no hay ni un solo modelo 3D real, esqueleto o animación.

Escalas usadas:
- **Gravedad**: 🔴 crítica (rompe la lectura del juego como FPS militar) · 🟠 alta · 🟡 media · ⚪ baja.
- **Coste**: S (horas) · M (1–2 días) · L (varios días) · XL (semanas).
- **Depende de**: lo que hay que tener antes.

## 1. Tabla resumen

| # | Problema | Gravedad | Coste | Depende de |
|---|---|---|---|---|
| A1 | Personajes formados por 5 cajas y una esfera, sin esqueleto ni animación | 🔴 | XL | Modelo humano riggeado + animaciones (A8) |
| A2 | Arma en primera persona = 3 cajas negras; sin manos ni brazos | 🔴 | L | Modelo de arma, brazos (A1) |
| A3 | Iluminación con dominante naranja; cielo de un solo tono marrón | 🔴 | S | HDRI |
| A4 | Terreno plano infinito con un único material; "loma" = rampa recta | 🔴 | L | Sistema de terreno (Terrain3D) |
| A5 | Edificios = 4 muros-caja + losa; sin marcos, tejado, interior ni desgaste | 🔴 | L | Texturas PBR, props |
| A6 | Ausencia casi total de vegetación (unos cilindros/esferas en el bosque) | 🔴 | M | Modelos de vegetación, MultiMesh |
| A7 | Texturas propias generadas por código: escala y repetición evidentes | 🟠 | M | Texturas PBR (Poly Haven/ambientCG) |
| A8 | Sin animaciones de personaje (deslizamiento rígido, "agacharse" baja cajas) | 🔴 | L | Esqueleto (A1) |
| A9 | Caminos = cajas planas de 2 cm con borde recto, sin cunetas ni transición | 🟠 | M | Terreno (A4) |
| A10 | Composición: casas idénticas en rejilla sobre llanura vacía; nada indica que la aldea esté habitada | 🟠 | M | Props (A5), terreno (A4) |
| A11 | HUD: texto de 11–12 px sobre el cielo sin fondo; brújula sobre banda semitransparente marrón | 🟠 | S | — |
| A12 | Props (barreras, sacos, mesas) = cajas sin forma | 🟠 | M | Modelos de props |
| A13 | Escala: personajes de 1,7 m pero torsos de 44 cm y cabeza esférica; puertas 1,2 × 2,1 m correctas; muros de 30 cm correctos | 🟡 | — | A1 |
| A14 | Postprocesado: niebla y tonemapping intentan "dar ambiente" a geometría pobre | 🟡 | S | A3 |
| A15 | Sin LOD real, sin oclusión; vegetación por celdas (MultiMesh) sí existe | 🟡 | M | A6 |

## 2. Detalle por área

### 2.1 Geometría provisional visible (A4, A5, A9, A12)
- `map_builder.box()` genera **todo** el mapa: muros, techos, caminos, sacos terreros, barreras, garita, pozo.
- Los techos son una losa plana de 25 cm que sobresale 30 cm por cada lado (capturas 1 y 3): se ven como tapas.
- Los caminos son cajas de 2 cm (captura 4): bordes rectos perfectos sobre el suelo.
- La "loma" sur (captura 2) es una cuña de pendiente constante: bordes de arista dura y sin variación.
- **Se conserva** como colisión, navegación y depuración (prohibido como visual final).

### 2.2 Personajes (A1, A8, A13)
- `HumanoidBody.PARTS`: caja de piernas 0,36 × 0,86, caja de torso, dos cajas de brazos y una esfera de cabeza; el
  "equipo" (M11) es una semiesfera y dos cajas más. Captura 4: siluetas negras ilegibles a 20 m.
- Sin esqueleto: no hay locomoción, ni reposo, ni reacción a impactos; agacharse desplaza cajas.
- Facciones sólo por color plano del material.
- Las `HitZone` (cajas de colisión por zona) son correctas como **hitboxes** y deben conservarse, ancladas a huesos.

### 2.3 Primera persona (A2)
- `PlayerEquipment` construye el arma con cajas y cilindros; no hay brazos ni manos.
- Captura 1–4: el arma ocupa el cuadrante inferior derecho como un bloque negro sin materiales ni detalle.
- Hay balanceo y retroceso procedurales (se conservan); no hay animación de recarga visual, sólo temporizador.
- No hay cámara/viewport separados para el arma → riesgo de atravesar paredes.

### 2.4 Materiales y texturas (A7)
- Texturas M11 generadas por `tools/generate_textures.py` (ruido) + ambientCG de PR #5; aplicadas en triplanar con
  escala única: repetición visible en el suelo (captura 2) y en los muros (captura 3).
- Sin mapas ARM coherentes, sin variación por objeto, sin desgaste en esquinas ni zócalos.

### 2.5 Iluminación y atmósfera (A3, A14)
- `ProceduralSkyMaterial` con tonos ocres + niebla con color de horizonte + tonemapping fílmico → toda la imagen tira
  a naranja/marrón; el cielo es una banda uniforme sin nubes (capturas 1–4).
- La luz ambiental sale del cielo naranja → sombras marrones, sin separación de planos.
- No hay HDRI ni referencia de exposición.

### 2.6 Terreno y vegetación (A4, A6, A9)
- Suelo = caja de 400 × 400 m con una textura; horizonte recto (captura 2).
- El "bosque" son troncos cilíndricos con copas esféricas; no hay hierba, arbustos ni rocas.

### 2.7 Edificios y composición (A5, A10)
- 8 casas idénticas de 8 × 6 × 3 m en dos filas simétricas a ±16 m del eje de la carretera.
- Sin marcos ni carpintería en huecos, sin tejados inclinados, sin interiores, sin vallas, sin cableado, sin objetos.
- El pueblo no "cuenta" nada: no hay huertos, tendederos, coches, basura, leña, animales…

### 2.8 HUD (A11)
- Texto pequeño (≈ 12 px a 720p) en blanco/gris directamente sobre el cielo, sin sombra ni panel (capturas 1–4).
- Lista de escuadra arriba a la derecha y objetivos arriba a la izquierda con la misma jerarquía visual.
- Brújula legible pero con fondo marrón translúcido que se funde con el cielo.
- Sin escalado explícito por resolución (Control a tamaño fijo).

### 2.9 Rendimiento (A15)
- Existen presets, distancias por preset y MultiMesh de vegetación (M12). Falta: LOD de mallas, occlusion culling,
  compresión VRAM de texturas importadas, medición en la GTX 1650.

## 3. Orden de ataque (por dependencia)
1. **Iluminación de referencia** (A3, A14) — barato y cambia toda la lectura.
2. **Terreno + materiales PBR** (A4, A7, A9) con Terrain3D.
3. **Assets externos**: vegetación, rocas, props (A6, A12) de Poly Haven (CC0).
4. **Edificios** con piezas reales: huecos con marco, tejado inclinado de teja, interiores (A5, A10).
5. **Personaje humano riggeado** + animaciones retargeteadas + uniforme y equipo por facción (A1, A8, A13).
6. **Viewmodel**: arma ficticia detallada + brazos (A2).
7. **HUD** (A11).
8. **Rendimiento**: LOD, oclusión, compresión (A15).

Todo ello primero en la **vertical slice** de 60 × 60 m (centro de la aldea de Valle Seco: la calle principal entre
`HouseW2` y `HouseE2`, el pozo y los muros de la plaza). No se expande al resto del mapa sin aprobación del usuario.
