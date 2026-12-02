# ADR-0018: Campaña y guardado (M10)

- Estado: Aceptado (2026-12-02). Amplía ADR-0016.

## Contexto
M10 pide campaña, persistencia y guardar/cargar. El estado entre operaciones ya vive en `BaseSession` (M8) y `Roster`
ya sabía pasarse a diccionario. Faltaban el orden de operaciones, el disco, la compatibilidad y qué hacer con los caídos.

## Decisión
- **`CampaignData` (Resource)**: operaciones en orden; cada una se desbloquea al cumplir la anterior. Campaña actual:
  `resources/campaign/campana_paso_dorrak.tres` (Ejercicio Cerrojo → Operación Valle Seco).
- **Guardado = JSON** en `user://campaign.save` con `version` (hoy 1): campaña, escuadra, equipo (rutas de recursos),
  operaciones cumplidas, operación elegida y registro. Texto legible y fácil de migrar; nada de `Resource` serializados
  (evita cargar código desde un archivo editable).
- **Autoguardado** tras archivar cada informe y al desplegar. No hay guardado a mitad de operación: abandonar o
  reiniciar desde la pausa no cambia la campaña.
- **Carga tolerante**: campos que faltan → valores por defecto; versión mayor o archivo dañado → no se carga y se avisa.
- **Reservas**: `BaseSession.RESERVE_IDS` (Duarte, Nkemelu, Sorin). Tras cada informe, `Roster.reinforce` completa la
  escuadra hasta 3 miembros vivos con reservas aún no usadas. Los mapas no las colocan: `Squad` las crea junto al jefe
  al desplegar (vale para cualquier mapa).
- **Menú principal**: "Continuar campaña" (si hay partida) y "Nueva campaña" (pide un segundo clic si sobrescribe).

## Consecuencias
- Una sola ranura de guardado. Varias ranuras = cambiar `save_path` (sin demanda todavía).
- Las misiones rápidas del menú no tocan la campaña.
- Si las reservas se agotan, el jugador despliega con menos compañeros (o solo).
