# ADR-0016: Base de operaciones y estado entre operaciones (M8)

- Estado: Aceptado (2026-12-02). Ampliado por ADR-0018 (campaña, guardado y reservas).

## Contexto
M8 cierra el bucle base → operación → base: elegir operación y leer su briefing, elegir equipo, ver el estado de la
escuadra y que el resultado de cada operación tenga consecuencias (heridos que no despliegan, caídos que no vuelven).
Las reglas del proyecto piden autoloads mínimos y lógica pura testeable; M10 añadirá guardado en disco.

## Decisión
- **`Loadout` (Resource)**: arma, cargadores (incluido el cargado, 1–10) y vendas (0–6). Su peso sale del mismo
  `Inventory` que usa el jugador, así la base y el juego no pueden discrepar.
- **`Roster` (RefCounted puro)**: miembros por id de identidad con estado Apto / Herido / Caído, operaciones hechas y
  recuperación. Un herido se pierde la siguiente operación; un caído no vuelve. `to_dict`/`from_dict` preparan M10.
- **`BaseSession` (RefCounted)** con `static var current` (dura toda la ejecución, sin autoload) y
  `static var in_operation`. Los mapas sólo consultan `BaseSession.deployed()`, que es `null` salvo al desplegar desde la
  base: el campo libre, las misiones rápidas del menú y las pruebas no cambian.
- Al desplegar: `PlayerEquipment` toma el `Loadout`; `Squad` deja en la base (libera) a los miembros no aptos.
- Al terminar: `MissionManager` calcula `squad_status` (muerto / herido = <60 % de salud o sangrando / bien), lo pone en
  el informe y, si hay sesión desplegada, lo archiva (`file_report`) una sola vez. El informe vuelve a la base y allí no
  se ofrece "repetir" (las bajas cuentan).
- **Pantalla de base** (`scenes/ui/operations_base.tscn`): tres paneles (operaciones + briefing, equipo con peso y
  efecto en la velocidad, escuadra + registro) construidos por código con `UiStyle`.

## Consecuencias
- Sin persistencia: cerrar el juego reinicia la base (M10).
- Sin reemplazos: si caen los tres, se despliega solo. Se decidirá con la campaña (M10).
- "Reiniciar" desde la pausa durante una operación sigue disponible (no se ha archivado nada todavía).
