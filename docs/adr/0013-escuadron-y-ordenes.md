# ADR-0013: Escuadrón del jugador y órdenes (M5)

- Estado: Aceptado (2026-12-02).

## Contexto
El jugador lidera tres compañeros. Las órdenes no deben convertir a los NPC en marionetas: NPC_AI_DESIGN §2 pide que sean
consideraciones de peso dentro del cerebro Utility.

## Decisión
- **`Squad` (Node hijo del jugador)** guarda orden (seguir, mantener, mover a, reagrupar), formación (columna, cuña,
  línea), reglas de enfrentamiento (fuego libre, devolver fuego, no disparar) y la petición de sanitario. Adopta al
  empezar los NPC con `squad_member = true` de la facción del jugador.
- **Las órdenes son conductas puntuadas** que se añaden al cerebro del miembro: `Seguir` (0.35–0.75 según distancia al
  hueco; 0.9 al reagrupar), `Mantener` (0.35–0.5), `Curar` (0.95, sólo sanitario). Cubrirse/Atacar siguen compitiendo:
  un compañero bajo fuego se cubre aunque la orden sea seguir. Las reglas de enfrentamiento anulan Atacar.
- **Investigar se desactiva en miembros del escuadrón**: el jefe decide dónde mirar; ellos vigilan su sector.
- **Geometría de formación pura** (`Squad.slot_offset/sector_dir`, en el marco del jefe) → probada sin escena.
- **Disciplina de fuego para todos los NPC**: no disparan si un no hostil está a <0,9 m de la línea de tiro.
- **Avisos** (`Squad.say` → señal `callout`): contacto con rumbo y distancia, recargando, herido, baja, vendándose,
  fuego amigo. Limitados a uno igual cada 3 s. Se muestran como mensaje en el HUD (voz: M11).
- **Menú radial** (`OrderWheel` en el HUD, tecla V mantenida): el HUD consume el ratón mientras está abierto, así que la
  cámara no se mueve al elegir.
- Vendarse (`BandageBehavior`) es común a todos los NPC.

## Consecuencias
- Sin marcadores en el mundo para "mover a" (se usa el punto bajo el punto de mira); se valorará tras prueba manual.
- No hay revivir (sólo vendar/curar 25 PV); munición compartida pendiente (M7 si hace falta).
- Las relaciones entre personajes aún no cambian el comportamiento (M10 con la persistencia).
