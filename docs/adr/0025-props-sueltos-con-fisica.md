# ADR-0025: Props sueltos con física y materiales triplanar para las armas

- Estado: Aceptado (2026-12-03). Sustituye el punto «Rompibles» de ADR-0024.

## Contexto
Al probar la zona, el usuario vio objetos flotando (lo que había encima de una caja rota se quedaba en el aire),
fragmentos que salían volando, objetos que no reaccionaban a los tiros y un arma «de plástico». Los modelos de
armas se generan por código sin UV y con colores planos.

## Decisión
- **`Breakable` pasa a `RigidBody3D` congelado** (`FREEZE_MODE_STATIC`: cuesta lo mismo que un cuerpo estático y
  sigue parando balas). Al recibir un tiro se descongela y recibe un impulso; al romperse o moverse despierta, con
  una consulta de forma justo encima, los props sueltos que tenía apoyados, que caen. Con `hit_points = INF` el prop
  sólo se mueve (barriles, bidones, neumáticos…). La masa sale del volumen de la caja de colisión y una densidad por
  tipo. El modelo se reengancha bajo el cuerpo al arrancar para que se muevan juntos.
- Los fragmentos se desploman donde estaba el prop; sólo los cercanos al impacto salen despedidos.
- **Armas**: `weapon_materials.gd` sustituye los colores planos por materiales PBR con texturas propias repetibles
  (metal, polímero, goma) proyectadas en triplanar en el espacio del modelo, conservando el color como tinte. Lo usan
  el arma en primera persona y los NPC.

## Consecuencias
- La navegación no se recalcula cuando un prop se mueve (los props son pequeños; aceptable en la zona de prueba).
- Coste de física sólo de los props despiertos; sin medir en la GTX 1650.
