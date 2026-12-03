# ADR-0024: Efectos de combate con calcomanías, objetos rompibles y HUD gráfico

- Estado: Aceptado (2026-12-03). Amplía ADR-0023 (sólo zona de prueba visual hasta su aprobación).

## Contexto
El usuario pidió sangre y heridas, objetos que se rompan e indicadores gráficos en vez de texto (postura, salud,
munición). Los impactos eran esferas que desaparecían y el HUD eran etiquetas. Todo debe funcionar con render por
software (pruebas y capturas) y sin assets de procedencia dudosa.

## Decisión
- **Texturas de efectos propias**, generadas con semilla fija por `tools/generate_fx_textures.py` (numpy + PIL):
  salpicaduras, charco, herida, agujero de bala con mapa de normales, polvo, gota, chispa y esquirla.
- **`ImpactEffects`** (estático, sin autoload) crea `Decal` y `CPUParticles3D` de un solo disparo según el material
  balístico. Carne: niebla y salpicadura hacia atrás, mancha en la pared de detrás (rayo de hasta 2,8 m) y goteo en
  el suelo. Resto: agujero con normal (salvo tierra), polvo, esquirlas y chispas en metal. Límites: 96 marcas y 64
  manchas de sangre; las más antiguas se borran.
- **Capas de render**: los personajes van en la capa 2 (`CHARACTER_LAYER`). Las calcomanías del mundo la excluyen de
  su `cull_mask` y las heridas sólo la incluyen; cada herida va en un `BoneAttachment3D` del hueso más cercano, así
  sigue al cuerpo animado o caído.
- **Rompibles**: `Breakable` (`StaticBody3D`) recibe `on_bullet_hit`, resta vida y al romperse sustituye el modelo por
  fragmentos `RigidBody3D` con el material del propio modelo (capa 0: ni bloquean balas ni hacen tropezar), polvo y
  sonido; se congelan a los 6 s y hay un máximo de 160. `generate_slice.gd` marca qué props son rompibles.
- **HUD gráfico** dibujado con primitivas 2D en `scripts/ui/hud_widgets.gd` (clases internas, sin `class_name`): postura,
  muñeco de daño por zonas, barras de salud y aguante, gota de sangrado, munición en muescas y cargadores, modo de
  fuego, marcador de impacto (señal `PlayerEquipment.hit_confirmed`) y arcos de dirección del daño. Viñeta de sangre por
  shader.

## Consecuencias
- Sin texturas externas nuevas; los efectos se rehacen con un script.
- Coste acotado por los límites de marcas y fragmentos; **sin medir** en la GTX 1650.
- Los mapas antiguos también reciben impactos, sangre y HUD (código compartido), pero sólo la zona de prueba tiene
  rompibles, como pide la suspensión de nuevas funciones fuera de ella.
