# Hito 1 — Prototipo gris de combate (diseño)

> Fecha: 2026-12-08. Aprobado por el autor en la conversación. Base: GDD §3–§6, §9–§11.

## Por qué
**Comprobar que el bucle es divertido antes de producir arte** (GDD §9). Importa cómo se siente tocar, el ritmo de las fases, el jefe y el primer reinicio, no la cantidad de contenido.

## Objetivos
1. **Toque + combo + ataque automático:** cada toque daña; la barra se llena con unos 20 toques, se vacía si dejas de tocar y, al llenarse, dispara un golpe fuerte. La arquera también ataca sola. Tocar rinde unas **4×** lo que da el automático.
2. **El enemigo pega** y la arquera puede **morir**: retrocede **2 fases** (nunca antes del inicio de la zona).
3. **1 zona de 10 fases** con 5–10 enemigos por fase, y un **jefe** (el espantapájaros).
4. **Jefe con "Aviso y respuesta"** (decisión del autor): suena la **campana**, hay ~1,5 s para activar el **espíritu protector** (botón con recarga, la defensa activa del GDD §3). Si se activa a tiempo, el golpe fuerte se bloquea; si no, quita mucha vida. Activarlo sin aviso lo gasta.
5. **Furia del jefe:** pasados 30 s pega más y más rápido hasta matar a la arquera.
6. **Loot básico:** solo el hueco **arco**, con un atributo (+% de daño). Se equipa solo si es mejor.
7. **Mejoras con oro** (se pierden en la Siega): daño de toque, daño automático, vida.
8. **1 Siega + Yggdrasil mínimo:** la Siega se desbloquea al vencer al jefe por primera vez; da **Semillas** según la fase más alta. Yggdrasil tiene 3 talentos con niveles (daño de toque, daño automático, oro) que no se pierden.
9. **Guardado local mínimo** (decisión del autor): JSON con número de versión en el dispositivo o navegador.

## No objetivos (llegan después)
Rarezas, otros 5 huecos, atributos múltiples, desguace, herrería, Salón de Sagas (hito 2); más zonas, progreso sin conexión, simulador (hito 3); arte final, esqueleto, sonido (hito 4); nube, anuncios, idiomas (hito 5); habilidades de invocación ofensivas; puntos débiles y demás mecánicas de jefe.

## Anti-objetivos
- Lógica de juego dentro de nodos o temporizadores de Godot: rompería el simulador y el progreso sin conexión (GDD §10).
- Números fijos en el código: todo valor ajustable va en `balance/*.csv`.
- Recoger cualquier dato del jugador (privacidad, CLAUDE.md).

## Restricciones
- Godot 4.7.2, GDScript con tipado estático, gdlint limpio.
- `src/core/` sin nodos; **pasos de tiempo fijos** de **0,1 s**: el combate avanza igual con 60 fps, con 20 fps y en tests.
- Números con `BigNum` en todo lo que escala (vida, daño, oro, costes).
- Cobertura ≥ 80 % en `src/core/` y `src/services/`.
- Exportación web sin hilos (ya en la CI del hito 0).

## Enfoques considerados
| Enfoque | Qué supone | Veredicto |
|---|---|---|
| **A. Núcleo puro con pasos fijos y eventos** | `core` simula y devuelve eventos; `game` solo dibuja | **Elegido.** Es lo que fija el GDD §10; reutilizable por el simulador y el progreso sin conexión |
| B. Combate en nodos (Timer, AnimationPlayer) | Rápido de montar en el editor | Descartado: no se puede testear ni simular sin pantalla |
| C. Núcleo puro con pasos variables (`delta`) | Menos código | Descartado: resultados distintos según los fps |

## Diseño

### Núcleo (`src/core/`)
- **`GameState`** (datos puros, serializable): fase actual y máxima, oro, niveles de mejoras, arco equipado, Semillas, niveles de talentos, Siega desbloqueada, semilla del azar.
- **`Balance`**: lee `data/*.json` y expone fórmulas (vida y daño del enemigo por fase, oro por enemigo, coste de mejora por nivel, Semillas por fase…). Recibe los datos ya cargados para que los tests puedan pasar los suyos.
- **`Battle`**: el combate de una fase o del jefe.
  - `tick()` avanza 0,1 s; `tap()` registra un toque; `activate_shield()` el espíritu protector.
  - Devuelve **eventos** (daño hecho/recibido, crítico de combo, enemigo muerto, fase superada, campana, golpe bloqueado, furia, muerte, loot, oro).
  - El tiempo real de la pantalla se acumula y se consume en pasos de 0,1 s (`Accumulator` o equivalente).
- **Azar con semilla** (`RandomNumberGenerator` con semilla guardada en el estado): mismo resultado en tests y simulador.
- **`Upgrades`, `Talents`, `Harvest` (Siega), `Loot`**: reglas pequeñas y testeadas.

### Servicios (`src/services/`)
- **`SaveService`**: guarda y carga `user://save.json` (`{"version": 1, "state": {...}}`). Guarda al superar una fase, al morir, al comprar y al hacer la Siega. Si el archivo está corrupto o es de otra versión desconocida, empieza partida nueva **sin borrar** el archivo (lo renombra a `save.bad.json`). Las migraciones se añaden cuando cambie la versión.

### Presentación (`src/game/`)
- Distribución de la §6 del GDD: combate en el ~60 % superior (arquera a la izquierda, enemigo a la derecha), fila de habilidades (espíritu protector) y **5 pestañas** abajo. Funcionan **Mejoras**, **Equipo** (solo el arco) y **Yggdrasil**; **Herrería** y **Salón de Sagas** salen desactivadas.
- **Arte provisional:** el concepto maestro recortado (arquera y espantapájaros). Los enemigos normales usan el espantapájaros más pequeño y tintado.
- Respuesta al toque: número de daño flotante, pequeño temblor en el golpe de combo. La campana: texto y destello grandes.
- La Siega: botón con la cantidad de Semillas que daría y confirmación.

### Datos (`balance/*.csv` → `data/*.json`)
Valores iniciales **(propuesta de Claude; se ajustan en el CSV, no son decisiones cerradas)**:

| Parámetro | Valor inicial |
|---|---|
| Paso de tiempo | 0,1 s |
| Enemigos por fase | 5 + ⌊fase/2⌋ (5–10) |
| Vida del enemigo | 10 · 1,55^(fase−1) |
| Golpe del enemigo | 2 · 1,4^(fase−1) cada 2 s |
| Oro por enemigo | 2 · 1,5^(fase−1) |
| Arquera | daño de toque 1; automático 1 golpe/s de 2 (2× el toque, para que tocar a 4–5 toques/s rinda ~4×); vida 50; regenera 1 %/s |
| Combo | 20 toques para llenarse; se vacía 4 puntos/s tras 1 s sin tocar; golpe = 10× daño de toque |
| Jefe | vida = 12× la del enemigo de la fase 10; golpe normal = enemigo fase 10, cada 2 s |
| Campana | cada 8 s; aviso 1,5 s; golpe fuerte = 40 % de la vida máxima de la arquera |
| Espíritu protector | recarga 5 s; bloquea si se activa durante el aviso |
| Furia | a los 30 s; cada 5 s: daño ×1,5 e intervalo ×0,85 |
| Mejoras | +1 (toque), +2 (automático), +10 (vida) por nivel; coste 5 · 1,15^nivel |
| Jefe: oro | 10× el oro del enemigo de su fase |
| Loot | 8 % por enemigo, el jefe siempre suelta 1; arco con +(5–15) % × (1 + 0,2·(fase−1)) de daño |
| Semillas de la Siega | ⌊fase_máx_ciclo² / 10⌋ (fase 11 tras el primer jefe → 12 Semillas) |
| Talentos | 3 talentos × 5 niveles; +10 % por nivel; coste en Semillas = nivel + 1 |
| Muerte | retrocede 2 fases (mínimo fase 1) |

### Flujo de partida
- **Sin fin (decisión del autor):** tras vencer al jefe se sigue en la fase 11, 12… con la misma zona y enemigos más fuertes. **Cada 10 fases hay un jefe** (tras las fases 10, 20, 30…), con las fórmulas evaluadas en esa fase. La zona visible es siempre la misma; el número de "vuelta" sube.
- *(Decisiones de Claude, ajustables:)*
  - **Fases:** los enemigos salen de uno en uno, con 0,5 s de pausa entre uno y otro. Al morir el último, se pasa sola a la siguiente fase (o al jefe). No hay opción de quedarse repitiendo: el "muro" es morir una y otra vez, y eso empuja a hacer la Siega.
  - **Muerte:** se retroceden 2 fases sin bajar del inicio de la zona (fase 10·k + 1), con la vida llena. Morir ante el jefe de la fase 10 lleva a la fase 8. La partida sigue sola.
  - **Combo:** cuentan todos los toques. Al llenarse, el golpe fuerte sale al instante contra el enemigo actual y la barra vuelve a 0. Lo de "tocar = ×4" es un objetivo de equilibrio que se comprueba con un test, no una regla del código.
  - **Jefe:** la primera campana suena 8 s después de aparecer el jefe. El golpe fuerte cae justo al acabar el aviso. Si el espíritu está recargando, el golpe no se puede evitar. El espíritu bloquea solo el golpe de la campana. La furia multiplica los golpes normales, no el de la campana (que es el 40 % de la vida máxima). El reloj de furia empieza de cero en cada intento.
  - **Siega:** se desbloquea al llegar a la fase 11 en el ciclo actual. Da ⌊fase_máx_ciclo² / 10⌋ Semillas (12 la primera vez). Reinicia la fase (a 1), el oro, las mejoras y el arco (GDD §5: el equipo se pierde). Se conservan las Semillas, los talentos y el récord histórico.
  - **Loot:** se compara solo el % de daño. Un arco peor se descarta y sale un aviso corto. La pestaña Equipo muestra el arco equipado. El bonus es (5–15) % × (1 + 0,2·(fase − 1)): entre el 14 y el 42 % en la fase 10. Esta fórmula sustituye a la de la tabla.

## Qué queda al constructor
Nombres de clases y archivos; formato exacto de los CSV; cómo se dibujan barras, números y destellos; reparto de pruebas; orden de las tareas.
