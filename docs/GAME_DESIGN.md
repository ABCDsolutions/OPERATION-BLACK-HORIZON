# Diseño de juego — Operation Black Horizon

> Estado de cada sección: **[implementado]**, **[parcial]** o **[diseño, no implementado]**.

## 1. Visión
FPS táctico militar semirrealista, un jugador, offline. El jugador lidera un equipo de cuatro (él + tres NPC) en
operaciones dentro de una región ficticia. La experiencia busca **tensión, decisión e identidad de escuadrón**:
información incompleta, enemigos que reaccionan con lógica, compañeros con nombre e historia que sobreviven (o no)
entre operaciones.

Pilares:
1. **Cada bala importa**: letalidad alta, heridas con consecuencias, poca información en HUD.
2. **El escuadrón está vivo**: compañeros autónomos y creíbles; las órdenes son intención, no teleguiado.
3. **El mundo no espera al jugador**: patrullas, civiles con rutinas, clima y hora del día que cambian la táctica.
4. **Rejugabilidad con sentido**: variaciones procedurales sobre misiones diseñadas a mano, reproducibles por semilla.

Fuera de alcance inicial: vehículos, multijugador, mundo abierto extenso.

## 2. Mundo y narrativa [diseño, no implementado]
- **Región**: la Meseta de Valdorra, zona fronteriza semirrural ficticia (granjas, aldeas de piedra, carreteras de grava,
  una pequeña base aérea abandonada). Clima continental: niebla matinal, tormentas de verano.
- **Facciones** (borrador):
  - **TF Horizon** (jugador): grupo de tareas internacional de estabilización, recursos limitados.
  - **Frente del Dorrak**: milicia insurgente local, bien armada, conoce el terreno.
  - **Contratistas Sable**: seguridad privada que opera por su cuenta; relación ambigua.
  - **Civiles de Valdorra**: población atrapada; su confianza cambia según las acciones del jugador.
- **Escuadrón inicial** (nombres provisionales, personajes originales): Sgto. **Mara Ivek** (jefa de equipo, tiradora),
  Cabo **Tomás "Brasa" Ferreira** (ametrallador), Soldado **Lena Okafor** (sanitaria).

## 3. Jugador
### 3.1 Movimiento [implementado — M1]
| Estado | Velocidad base (m/s) | Ruido de pasos (0–1) |
|---|---|---|
| Trote (por defecto) | 3.4 | 0.55 |
| Paso lento (X) | 1.6 | 0.20 |
| Carrera (Shift, sólo hacia delante) | 5.6 | 1.00 |
| Agachado / agachado lento | 1.9 / 1.0 | 0.25 / 0.12 |
| Cuerpo a tierra | 0.65 | 0.10 |

- Multiplicadores: lateral ×0.85, atrás ×0.65, agotado ×0.85, carga (18 kg por defecto) hasta −25 % a 45 kg.
- **Inercia**: aceleración 10 m/s², frenado 12 m/s², carrera 5 m/s² (arranque pesado), cuerpo a tierra 3 m/s², aire 1.2 m/s².
- **Posturas**: de pie 1.8 m, agachado 1.25 m, tumbado 0.6 m; transición a 3.2 m/s de altura; no se puede levantar sin espacio.
  Saltar estando agachado/tumbado = levantarse. Correr estando agachado = levantarse si hay espacio.
- **Salto** bajo (~0.66 m), cuesta estamina. Pendientes caminables hasta 46°.
- **Inclinación** Q/E (0.32 m, 10°), se acorta si hay pared; no disponible corriendo ni tumbado.
- **Cámara**: balanceo sutil al andar (desactivable), respiración visible con fatiga, FOV +4° en carrera, “golpe” al aterrizar.
- Los pasos emiten la señal `footstep(posición, ruido)` que usará la percepción auditiva de la IA (M4).

### 3.2 Estamina y fatiga [parcial — M1]
- Estamina 0–100. Correr gasta 11/s (×1.0–1.6 según carga), saltar 12, aterrizaje duro 10.
- Recuperación 9/s tras 1.3 s sin gastar; ×0.6 moviéndose; ×1.25 agachado; ×1.6 tumbado.
- A 0 → **agotado**: no se puede correr ni saltar y se va más lento, hasta recuperar 30.
- **Pendiente (M2+)**: fatiga a largo plazo (carga + tiempo de misión), efecto en el balanceo del arma, heridas que limitan.

### 3.3 Salud y heridas [implementado — M2; incapacitación/reanimación pendiente para M5]
- 100 PV, **sin regeneración**. Zonas: cabeza ×4 (un disparo de fusil mata), torso ×1, brazos ×0.6, piernas ×0.7.
- Impactos de ≥12 de daño (salvo cabeza) causan **sangrado** (0.02 PV/s por punto de daño, máx. 4 PV/s): sin tratar mata.
- **Vendaje** (H): 4 s, te ralentiza al 50 %, se interrumpe al correr, consume una venda y detiene el sangrado.
- **Piernas heridas**: hasta −40 % de velocidad; con lesión grave no se puede correr. **Brazos heridos**: más balanceo y dispersión.
- **Caídas**: por encima de 7 m/s de impacto (≈2.5 m) daño a piernas: (v − 7) × 12.
- Muerte: cámara al suelo, controles desactivados, "HAS CAÍDO" → Esc → Reiniciar.
- Retroalimentación: viñeta roja al recibir daño y con salud baja; estado (sangrando, pierna/brazo herido) en texto.

### 3.4 Armas [implementado — M2]
| Arma | Rol | Munición | Cargador | Cadencia | Modos | Daño | V0 | Zoom |
|---|---|---|---|---|---|---|---|---|
| **AR-K7 Kestrel** | Fusil de asalto | K5 | 30 | 720 | Semi/Auto | 34 | 880 m/s | ×1.3 |
| **CX-11 Lince** | Carabina compacta | K5 | 30 | 850 | Semi/Ráfaga 3/Auto | 30 | 760 m/s | ×1.25 |
| **DMR-30 Halcón** | Tirador designado | K7 | 20 | 300 | Semi | 62 | 830 m/s | ×3 (mira) |

- Balística real: caída por gravedad, pérdida de velocidad por arrastre, daño ∝ (v/v0)² con mínimo, penetración de
  materiales finos (madera 5 cm sí; hormigón 25 cm no).
- Dispersión: cono según cadera/apuntado + movimiento + "bloom" por disparo; ×0.85 agachado, ×0.65 tumbado; +3° en el aire.
- Retroceso: patrón vertical con variación + deriva horizontal; ×0.8 apuntando, ×0.6 tumbado; el tirador recupera
  parte (50–60 %) al dejar de disparar.
- El cañón **se balancea** con la respiración (estamina) y las heridas de brazo, y la bala sigue al cañón.
- No se puede disparar corriendo; al dejar de correr hay un retardo (0.12–0.25 s) antes de poder disparar.
- Apuntar: zoom, −30 % velocidad, sin carrera, sensibilidad reducida. La DMR muestra una mira con retícula y marcas de caída.
- **Sin contador de munición**: T comprueba el cargador ("Lleno", "Mitad", "Poco"…); el HUD muestra cargadores de repuesto.
- El arma retrocede cuando hay una pared delante (no atraviesa muros).

### 3.5 Equipamiento e inventario [implementado — M2, básico]
- Un arma principal; se cambia en los **armeros** (F). Las cajas de munición rellenan hasta 6 cargadores y 4 vendas.
- Cargadores individuales con su número de balas; la recarga táctica guarda el parcial (recámara 30+1).
- Peso: equipo base 12 kg + arma + cargadores (vacío 0.15 kg + balas) + vendas → `MovementConfig.load_kg` →
  velocidad y gasto de estamina. Arma secundaria, granadas y slots de chaleco: pendientes.

### 3.6 Interacción [implementado — M2]
F con mensaje contextual a ≤2.2 m: puertas con bisagra (se abren alejándose de ti, las balas las atraviesan),
cajas de munición, armeros. Base `prompt()/interact()` lista para objetos de misión (M6).

### 3.7 Enemigos y sigilo [implementado — M3/M4]
Puesto enemigo amurallado (muros de 2,4 m con entradas al sur, oeste y norte) con 4 milicianos Dorrak; dos patrullan.
- **Te ven** de forma gradual: depende de la distancia, de si estás en su campo de visión, de tu postura (tumbado es mucho
  más difícil de ver), de si te mueves y de su experiencia. Primero sospechan y se acercan a mirar; al confirmarte,
  avisan por radio y combaten. Los muros bloquean la vista.
- **Te oyen**: correr se oye a 30 m, el paso lento casi nada; las paredes amortiguan. Los disparos se oyen en todo el mapa
  y atraen a investigar. Una bala que pasa cerca los estresa (supresión).
- Si rompes el contacto, buscan en tu última posición conocida y acaban desistiendo.
- Al recibir disparos estiman de dónde vienen, se cubren, disparan asomándose, recargan y huyen si se rompe la moral.
- Ajuste de dificultad y si el sigilo es divertido: **prueba manual pendiente**.

## 4. Escuadrón y órdenes [implementado — M5]
Equipo Horizon: Sgto. Mara Ivek "Halcón" (jefa de equipo, DMR), Cabo Tomás Ferreira "Brasa" (ametrallador) y Sdo. Lena
Okafor "Remedio" (sanitaria). Menú radial (mantener **V**, mover el ratón, soltar): seguir, mantener posición, mover a
(donde miras), reagrupar, cambiar formación (columna, cuña, línea), reglas de enfrentamiento (fuego libre, devolver
fuego, no disparar) y "sanitario: cúrame" (venda y +25 PV). Arriba a la derecha se ven la orden activa y el estado de
cada uno; sus avisos salen como mensajes. Obedecen, pero no a ciegas: bajo fuego se cubren primero.
Si se sienten útiles o estorban: **prueba manual pendiente**.

## 5. Misiones [implementado — M6, base]
Menú principal → "Misión: …" → briefing (semilla visible) → objetivos en pantalla y marcador azul en la brújula →
informe con resultado, objetivos, bajas, disparos y semilla ("R" repite con la misma). Fallan si caes o si pierdes
demasiados compañeros. Misión de ejemplo en el campo de pruebas: **Ejercicio Cerrojo** (observar sin ser visto,
neutralizar el puesto, recuperar el maletín —llegan refuerzos variables según la semilla— y extraer).
Ver MISSION_SYSTEM.md. Diez tipos (reconocimiento, rescate, defensa, patrulla, escolta, recuperación, evacuación,
investigación, supervivencia, infiltración), briefing → despliegue → objetivos → extracción → informe.

## 6. Primera vertical slice [implementado — M7, sin prueba manual]
Mapa semirrural "Valle Seco" (400×400 m) · 3 compañeros · 12 enemigos en 4 grupos · 5 civiles · 3 armas · operación
completa con objetivos principales, secundarios y ocultos · fuerza de reacción variable por semilla · extracción ·
informe con víctimas civiles.

**Operación Valle Seco.** Inserción a pie desde el sur. 1) Observar la aldea desde la loma (secundario: llegar sin ser
detectado). 2) Expulsar a la milicia de la aldea (control norte, dos patrullas, guardia de la casa de la radio, tirador
en una ventana) y recuperar el libro de claves. 3) Las claves revelan el granero de la granja Halim (y, como secundario,
la milicia de la granja). 4) Al registrar el granero llegan 3–4 milicianos por la carretera norte. 5) Extracción al
sureste. La torre de la colina noroeste (tirador + fusilero) domina el acceso oeste: se puede evitar o neutralizar.

**Civiles.** Cinco vecinos con nombre pasean por la aldea y la granja. Un disparo cercano, una bala que pasa cerca o una
herida les hace correr al refugio más próximo que no esté hacia el tirador y agacharse. Cada civil muerto aparece en el
informe; con dos la operación fracasa.

## 6b. Base de operaciones [implementado — M8, sin prueba manual]
Pantalla entre operaciones con tres paneles: **operaciones** (briefing, tipo, inteligencia, objetivos conocidos y reglas
sobre civiles), **equipo** (arma principal entre las tres, 1–10 cargadores, 0–6 vendas; muestra el peso total y cuánto
frena) y **escuadra** (estado de Ivek, Ferreira y Okafor y registro de operaciones). Tras el informe se vuelve a la base.
Un miembro herido (menos del 60 % de salud o sangrando al terminar) se pierde la siguiente operación; uno caído no vuelve.
Desde la base no se puede "repetir" una operación: las bajas cuentan.

## 6b2. Campaña [implementado — M10, sin prueba manual]
Campaña "El paso de Dorrak": Ejercicio Cerrojo y después Operación Valle Seco (se desbloquea al cumplir el ejercicio).
Se guarda sola tras cada operación; "Continuar campaña" la recupera. Si cae un compañero, llega un relevo de la reserva
(Duarte, Nkemelu, Sorin, por ese orden) hasta completar tres; agotada la reserva, se despliega con menos gente.

## 6c. Hora, clima y variaciones [implementado — M9, sin prueba manual]
Cada operación define las horas y climas posibles; la **semilla** elige (Valle Seco: 06:00, 10:00, 15:00, 18:00 o 23:00;
despejado, nublado, lluvia o niebla). Efectos jugables:
- **Noche**: los NPC tardan mucho más en verte y su alcance de vista baja a ~45 m. La **linterna** (L) te devuelve la
  visibilidad de día ante ellos.
- **Niebla**: nadie ve más allá de ~80 m (ni tú ni ellos). **Lluvia**: los pasos se oyen a un 60 % de distancia.
- **Variantes**: el tirador de la aldea cambia de casa, la dotación de la torre puede estar en un control de carretera al
  norte y la patrulla de la granja cambia de ruta.
- **Eventos**: con un 60 % llega una patrulla del bosque del oeste (entre 2:30 y 7:30 de operación); con un 25 % entra
  niebla a mitad de operación.

## 7. HUD [parcial — M1]
Minimalista: punto central (oculto al apuntar/correr), brújula en cinta con rumbo numérico, barra de estamina (sólo si no
está llena), postura/paso, arma + modo + cargadores de repuesto, mensajes breves, indicación de interacción, estado de
heridas y viñeta de daño.
F3 muestra diagnóstico. Sin minimapa por defecto (decisión de inmersión; reconsiderar tras pruebas de juego).

## 8. Preguntas abiertas
- ¿Perma-muerte de compañeros o sólo heridas graves con baja temporal? (propuesta: baja temporal en dificultad normal).
- ¿Guardado sólo entre misiones o también puntos de control? (propuesta: entre misiones + 1 checkpoint opcional).
