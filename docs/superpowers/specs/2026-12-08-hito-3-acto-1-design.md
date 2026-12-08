# Hito 3: Acto 1 completo (diseño)

> El autor delegó las decisiones de diseño: aquí están las opciones recomendadas que tomó Claude.
> Los números viven en `balance/zones.csv` y `balance/params.csv`.

## Intención

El hito 3 cierra el Acto 1 (Otoño) jugable de principio a fin, según GDD §11:
- las 4 zonas con sus jefes y todas las mecánicas de jefe del GDD §3;
- el espantapájaros como jefe de acto;
- el progreso sin conexión;
- un simulador de equilibrio que usa el mismo código que el juego.

**Fuera de alcance:**
- el Solsticio y el Acto 2;
- las viñetas pintadas;
- la experiencia (no hay sistema de nivel);
- anuncios ×2 y ampliar el tope sin conexión;
- el arte final.

## 1. Zonas

Son 4 zonas de 10 fases. El jefe aparece al final de las fases 10, 20, 30 y 40.

| Zona | Nombre | Jefe | Mecánicas | Vida × | Oro × |
|---|---|---|---|---|---|
| 1 | Campos de cosecha | Macho del Grano | campana | 12 | 10 |
| 2 | La aldea | Tomte furioso | campana + puntos débiles | 14 | 12 |
| 3 | Linde del bosque | Huldra | espinas + segunda fase con curación | 16 | 14 |
| 4 | Granero viejo | **El Espantapájaros** | las cuatro | 20 | 25 |

- **Furia:** todos los jefes la tienen, igual que en el hito 1.
- **Escalado de los jefes:** los multiplicadores de vida y oro sustituyen a `boss_hp_mult` y `boss_gold_mult`, que pasan de `params.csv` a la tabla de zonas.
- **Más allá de la fase 40:** hasta que llegue el Acto 2, las zonas se repiten en ciclo (la fase 41 usa la zona 1) y la dificultad sigue creciendo. El jefe de la fase 50 vuelve a ser el Macho del Grano.
- **Al vencer al Espantapájaros** se emite el evento `act_cleared` y la pantalla lo celebra. El Solsticio llegará en un hito posterior.

## 2. Mecánicas de jefe

Todas cuentan el tiempo en pasos enteros, en el núcleo (`Battle`). Los tiempos están en `params.csv`.

- **Campana** (aviso y respuesta): la del hito 1, sin cambios.
- **Puntos débiles:**
  - Cada 6 s aparece una runa en uno de 3 sitios del jefe (cabeza, pecho o piernas) durante 2,5 s.
  - El sitio se sortea con el generador de críticos, así el número de toques no altera el botín.
  - Un toque en la runa hace ×5 de daño y la consume.
  - La pantalla decide si el toque cayó en la runa y se lo dice al núcleo con `tap(spot)`. El núcleo solo acepta el sitio activo.
- **Espinas** (dejar de tocar):
  - Cada 11 s hay un aviso de 1 s y después 3 s de espinas.
  - Mientras hay espinas, el toque no hace daño ni llena el combo, y quita a la arquera el 4 % de su vida máxima.
  - El ataque automático y las invocaciones siguen funcionando; por eso el juego idle no se atasca.
- **Segunda fase con curación:**
  - La primera vez que el jefe baja del 50 % de vida, cambia de fase (evento `boss_phase`).
  - Desde entonces se cura un 1 % de su vida máxima por segundo.
  - Es un control de daño por segundo: si pegas poco, la furia acaba contigo.

## 3. Generadores de azar guardados

Esto resuelve el pendiente del hito 2.
- `GameState.rng(name)` da un generador por nombre (`loot`, `crit`, `forge`). Sus semillas iniciales son las de antes, así que una partida nueva se comporta igual.
- Su estado se guarda en la partida, en `rng_states`, como texto para no perder precisión.
- Cerrar y abrir el juego ya no repite el mismo botín.
- El guardado pasa a la versión 3. Las versiones 1 y 2 se siguen cargando y sus generadores empiezan desde la semilla.

## 4. Progreso sin conexión

El objetivo del GDD §3 es: repetir la fase más alta superada con seguridad, ganar oro y algo de botín, sin avanzar, sin morir y sin jefes.
- **Datos:** la partida guarda `last_seen`, la hora Unix del último guardado. Es el único dato nuevo y no es personal.
- **Tiempo que cuenta:** al abrir, se cuentan los segundos desde `last_seen`, con un tope de 8 h (`offline_cap_h`). Menos de 60 s no cuenta. Si el reloj va hacia atrás, el tiempo cuenta como 0.
- **Cálculo (`Offline.compute`):**
  - Usa el mismo combate. Sobre una copia del estado, ejecuta 60 s de combate en modo granja: sin toques, sin jefe y sin avanzar de fase.
  - Empieza en la fase `max_phase_cycle − 1` y baja hasta encontrar una fase **segura**: en la que la arquera nunca baja del 50 % de vida y mata al menos un enemigo. Prueba como mucho hasta el inicio de la zona anterior; si ninguna es segura, no hay ganancia.
  - El oro de la muestra se multiplica por `segundos / 60`.
  - **Botín:** los enemigos muertos × la probabilidad de caída × 0,5 (`offline_loot_factor`), con un máximo de 20 objetos (`offline_loot_cap`).
  - Los objetos se sortean con el generador `loot` en la fase de granja y entran por `Inventory.receive`, que respeta el desguace automático.
- **Pantalla:** al volver aparece un aviso «Mientras no estabas (X h Y min): +oro, N objetos».
- **Por qué una muestra y no la simulación completa:** 8 h son 288 000 pasos, demasiados al abrir el juego en un móvil. 60 s son 600 pasos por fase probada, deterministas y con el mismo código.

## 5. Simulador de equilibrio

- **`SimBot`** (en `src/core/`, testeable): un jugador automático configurable.
  - Toca a un ritmo dado (por defecto 5 toques/s).
  - Acierta las runas con cierta probabilidad.
  - Responde a la campana con el espíritu.
  - Deja de tocar con espinas.
  - Invoca en cuanto puede.
  - Compra la mejora más barata y los talentos.
  - Equipa lo que la flecha marca como mejor.
  - Hace la Siega cuando lleva 10 minutos sin subir su récord del ciclo.
- **Ejecución:** `tools/simulate.gd` lo ejecuta sin pantalla durante N horas de juego:
  `godot --headless --script tools/simulate.gd -- --hours 10`.
- **Informe:** escribe un informe Markdown en `reports/`:
  - minuto en que vence a cada jefe;
  - Siegas;
  - fase máxima por hora;
  - muertes.
- **Objetivos que vigila** (GDD §5):
  - la primera Siega llega entre los minutos 20 y 30;
  - los ciclos siguientes duran 1–3 h.

## 6. Resultado del simulador y ajuste

El primer pase del simulador mostró un muro. El daño y la vida de las mejoras crecían de forma lineal y los enemigos ×1,55 (vida) y ×1,4 (daño) por fase. El bot se quedaba en la fase 16–18 durante 10 horas: los enemigos lo mataban en 4 s.

**Ajuste** (solo números y una regla, todo en CSV):
- **Hitos de mejora:** toque, automático y vida duplican su efecto cada 12 niveles (`upgrade_milestone_every`, `upgrade_milestone_mult`, columna `milestone`).
- **Coste:** esas mejoras crecen ×1,14 por nivel (antes ×1,15).
- **Talentos:** pasan de 5 a 100 niveles. Con 5 se llenaban en dos Siegas y la meta-progresión se paraba.

**Barrido:** probé los hitos cada 10, 12, 13, 14, 15, 20 y 25 niveles, con costes de ×1,08 a ×1,15.
- Cada 10 niveles con ×1,09: el acto se superaba en 6 min.
- Cada 20 niveles con ×1,10: no se superaba en 12 h.

**Resultado elegido** (`reports/simulacion.md`, 12 h, semilla 1):
- Primera Siega hacia el minuto 31, en la fase 30. El objetivo era 20–30 min.
- Ciclos de 30–45 min. El bot hace la Siega pronto; un jugador que espere más tendrá ciclos de 1–3 h.
- El Espantapájaros cae hacia las 3,3 h. El muro es su furia: hay que hacer suficiente daño por segundo antes de que te mate. Bajar su vida a ×14 o ×16 no cambió nada.
- Récord en la fase 48 a las 12 h. El progreso sigue, cada vez más lento, hasta que el Solsticio dé la siguiente capa.

## Decisiones

- **Mecánicas por jefe:** se introducen de forma gradual, una zona tras otra. El Espantapájaros las combina todas.
- **Puntos débiles:** solo dañan más. Romper la armadura queda para jefes posteriores.
- **Espinas:** castigan solo el toque. Así un jugador que deja el móvil no se atasca.
- **Curación del jefe:** es un porcentaje fijo por segundo de su vida máxima. Funciona como control de daño por segundo.
- **Más allá de la fase 40:** las zonas se repiten en ciclo hasta el Acto 2.
- **Sin conexión:** una muestra de 60 s con el código real, un tope de 8 h, la mitad del botín y sin experiencia.
- **Economía:** hitos ×2 cada 12 niveles, coste ×1,14 y talentos hasta el nivel 100. Así el Acto 1 se supera en unas 3 h de juego activo.

## Riesgos

- El simulador puede mostrar que el muro de la Huldra (curación más espinas) está demasiado alto. Se reajusta con los números de `zones.csv` y `params.csv`, sin tocar código.
- El simulador va lento en GDScript, porque cada paso hace operaciones con BigNum. Si 10 h tardan demasiado, se simula menos tiempo o se aligera el bot.

## Pendiente conocido

- **Pestaña oculta en la web:** resuelto. Un hueco de más de 60 s entre fotogramas (pestaña oculta, app parada) cuenta como ausencia. Si el aviso de vuelta del sistema ya la cobró, no se paga dos veces.
- **Reloj adelantado:** mitigado. Al guardar se conserva la hora más alta, así que adelantar el reloj y volverlo atrás no da más horas hasta que el tiempo real la alcanza. Adelantarlo una y otra vez sigue dando ganancia: la validación anti-trampas completa (GDD §7) queda para la beta.
