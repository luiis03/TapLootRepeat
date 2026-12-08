# Hito 2: Bucle Diablo. Diseño

**Origen:** GDD §3, §4, §5 y §11. Las propuestas de números las hicieron los agentes `systems-designer` y `economy-designer` el 2026-12-08.

**Decisiones:**
- Las de diseño las tomó el autor o se delegaron a Claude, que eligió siempre la opción recomendada. La lista completa está al final.
- Los valores numéricos son puntos de partida. Se validan jugando y, a partir del hito 3, con el simulador.

## Intención
Convertir el arco de un solo número en un bucle de loot "a lo Diablo":
- caen objetos de colores en 6 huecos;
- se compara cada objeto con la flecha verde o roja;
- se desguaza y se mejora;
- las piezas Saga cambian la forma de jugar y se guardan para siempre en el Salón de Sagas.

Llegan además las dos primeras invocaciones activas.

**Anti-objetivos:**
- Que tocar deje de rendir ×3–5 sobre el automático.
- Que acumular un atributo, por ejemplo hallazgo o Semillas, rompa la economía.
- Que se pueda fabricar una Saga.

## Reparto en 3 PRs
1. **Botín y equipo** (`feat/hito-2-loot`): huecos, rarezas, atributos y su efecto en combate, inventario, flecha de comparación, desguace automático y guardado v2.
2. **Encantar y Sagas** (`feat/hito-2-sagas`): reforja, ascenso, materiales, los 4 efectos Saga y el Salón de Sagas.
3. **Invocaciones** (`feat/hito-2-espiritus`): cuervos de Odín, lobo y el efecto Hambre de Fenrir.

## 1. Objetos
- **Huecos:** `bow`, `hood`, `cape`, `bracers`, `boots`, `amulet`.
- **Rarezas** (`balance/rarities.csv`):

| Rareza | Atributos | Calidad q |
|---|---|---|
| Tosco | 1–2 (50/50) | 1,0 |
| Tallado | 3 | 1,15 |
| Rúnico | 4 | 1,3 |
| Saga | 4 + efecto | 1,5 |
| Divino | 4 + efecto ampliado | 1,75 |

  Divino está programado pero **bloqueado**: su peso es 0 hasta que exista el Solsticio. Hay un ajuste de depuración para activarlo.
- **Nivel del objeto:** la fase en que cae.
- **Valor de un atributo:** `U(mín, máx) × q × s(nivel)`.
  - `s(nivel) = 1 + 0,2·(nivel − 1)`, y solo se aplica a los atributos marcados como "escala".
  - Un objeto no repite atributo.
  - Cada hueco tiene su propia lista de atributos posibles (afinidad por hueco).
- **Atributos** (`balance/stats.csv`; mín y máx al nivel 1 en Tosco):

| id | Atributo | mín–máx | Escala | Tope total | Peso | Huecos |
|---|---|---|---|---|---|---|
| tap_pct | Daño de toque % | 4–10 | sí | — | 1,0 | arco, brazales, capa |
| auto_pct | Daño automático % | 4–10 | sí | — | 1,0 | arco, brazales |
| crit_chance | Prob. de crítico % | 1–3 | no | 50 | 1,0 | arco, capucha, brazales |
| crit_dmg | Daño de crítico % | 10–25 | sí | — | 1,0 | arco, capucha, amuleto |
| atk_speed | Velocidad de ataque % | 2–5 | no | 100 | 1,0 | arco, brazales, botas |
| boss_dmg | Daño a jefes % | 5–12 | sí | — | 1,0 | arco, amuleto |
| hp_pct | Vida % | 5–12 | sí | — | 0,7 | capucha, capa, botas, amuleto |
| armor | Armadura (% de K al caer) | 3–8 | no | (red. 75 %) | 0,7 | capucha, capa, brazales, botas |
| dodge | Esquiva % | 1–3 | no | 40 | 0,7 | capa, botas |
| regen | Regeneración (% vida/s) | 0,2–0,5 | no | 3 | 0,7 | capucha, capa |
| leech | Robo de vida % | 0,5–1,5 | no | 10 | 0,7 | capa, brazales |
| gold_pct | Oro extra % | 3–8 | no | — | 0,5 | botas, amuleto |
| find_pct | Hallazgo de objetos % | 3–8 | no | 150 | 0,5 | capucha, botas, amuleto |
| seeds_pct | Más Semillas % | 2–5 | no | — | 0,5 | amuleto |

- **Arco:** el arco del hito 1 desaparece. Su bonus pasa a ser el atributo `tap_pct` o `auto_pct` del objeto en el hueco de arco.

## 2. Caída
- **Probabilidad por enemigo:** `min(0,08 × (1 + hallazgo/100), 0,20)`. El hallazgo solo afecta a la probabilidad de caída.
- **Pesos de rareza en la fase f:**
  - Enemigo: Tosco 70, Tallado 25, Rúnico 4,5·m, Saga 0,5·m.
  - Jefe (nunca suelta Tosco): Tallado 72, Rúnico 25·m, Saga 3·m.
  - `m(f) = min(1 + 0,05·(f − 1), 4)`.
- **Jefe:** suelta 1, 2 o 3 objetos con pesos 40/40/20. Las fases de jefe son las múltiplos de 10.
  - El **primer jefe de la partida** suelta al menos un Rúnico.
  - **Protección de Saga:** tras 12 jefes seguidos sin Saga, el siguiente suelta uno. El contador sobrevive a la Siega.
- **Hueco del objeto:** uniforme entre los 6.

## 3. Atributos en combate (`S[x]` = suma de x en los huecos, con su tope)
- **Daño de toque y automático:** `(base + mejoras) × (1 + S[tap_pct|auto_pct]/100) × (1 + talento)`.
- **Crítico:**
  - Afecta al toque, al automático y al golpe de combo.
  - Probabilidad `S[crit_chance]/100`; si sale, el golpe se multiplica por `1,5 + S[crit_dmg]/100`.
  - Las tiradas usan un `crit_rng` propio, con semilla derivada de la principal, para que el número de toques no altere el loot.
  - El golpe de combo hace su propia tirada sobre el `toque sin crítico × 10`.
- **Velocidad de ataque:** cada tick, `prog += 10000 + round(100 × S[atk_speed])`. Hay ataque automático cuando `prog ≥ ticks_auto × 10000`, y entonces `prog −= ticks_auto × 10000`. Se cuenta en enteros para que sea exacto y no pierda la parte decimal del atributo.
- **Daño a jefes:** `× (1 + S[boss_dmg]/100)` sobre todo daño al jefe.
- **Vida:** `(base + mejoras) × (1 + S[hp_pct]/100)`.
- **Armadura:**
  - Cada objeto guarda su `pct`, que ya incluye la calidad. Sus puntos equivalen a `pct/100 × K(nivel)`, con `K(f) ∝ 1,4^(f−1)`.
  - La reducción en la fase actual es `A/(A + K(fase))`, con tope del 75 %.
  - Se calcula como `a/(1+a)`, con `a = Σ pct/100 × 1,4^(nivel − fase)`. Es equivalente y nunca desborda un float.
  - Así el equipo viejo pierde valor al avanzar.
- **Esquiva:** una tirada por golpe normal del enemigo (también con `crit_rng`).
- **Orden de un golpe normal:** esquiva → furia → armadura.
- **Campana del jefe:** ignora la esquiva y la armadura.
- **Regeneración:** `vida_max × (regen_base + S[regen])/100` por segundo.
- **Robo de vida:** `min(daño, vida_restante_enemigo) × S[leech]/100`. Por tick cura como mucho el 0,5 % de la vida máxima.
- **Oro extra:** `× (1 + S[gold_pct]/100)`, que se suma al talento de oro.
- **Semillas:** `⌊fase² / 10⌋ × (1 + S[seeds_pct]/100)`.

## 4. Inventario
- **40 huecos.** El objeto que cae entra en el inventario. Si el hueco correspondiente está vacío, se equipa solo.
- **Desguace automático:**
  - Es un ajuste del jugador: desactivado, hasta Tosco, hasta Tallado o hasta Rúnico. Nunca llega a Saga.
  - Si el hueco del objeto está vacío, se equipa aunque el desguace automático lo cubra.
  - Va desactivado por defecto.
  - Lo que cae con una rareza igual o menor se desguaza en el acto.
  - Con el inventario lleno, lo que cae se desguaza solo, así que nunca se pierden materiales.
- **Flecha de comparación:**
  - Puntuación de un objeto: `Σ peso × valor / medio`, donde `medio` es el valor medio del atributo en Tosco al nivel del objeto. La armadura usa su `pct`. Ser Saga suma +2.
  - Flecha verde si la puntuación supera en más de un 2 % a la del objeto equipado en ese hueco; roja si queda más de un 2 % por debajo; gris en el resto.
- **Materiales del desguace:**

| Rareza | Da |
|---|---|
| Tosco | 1 Astilla |
| Tallado | 1 Veta + 1 Astilla |
| Rúnico | 1 Polvo rúnico + 2 Vetas |
| Saga | 3 Polvos rúnicos |
| Divino | 5 Polvos rúnicos |

  El desguace no da oro.
- **En la Siega:** se pierden el equipo, el inventario y los materiales. El contador de protección de Saga y el Salón se conservan.

## 5. Encantar (PR 2)
- **Reforja:**
  - Vuelve a tirar el tipo y el valor de un atributo elegido; el resto queda bloqueado.
  - Coste: `5 × oro_enemigo(nivel) × k × 1,5^n`, con k = Tosco 1, Tallado 2, Rúnico 4, Saga 8 y n = reforjas previas de ese objeto.
  - El efecto Saga no se reforja.
- **Ascenso:**
  - Tosco → Tallado: 6 Astillas + 10 × oro_enemigo(nivel).
  - Tallado → Rúnico: 6 Vetas + 1 Polvo rúnico + 25 × oro_enemigo(nivel).
  - Al ascender se completan los atributos que le faltan a la nueva rareza, tirados con su calidad.
  - **No se asciende a Saga.**

## 6. Efectos Saga (PR 2; Fenrir en el PR 3)
- Un mismo efecto no se acumula: cuenta el mejor (Divino gana a Saga).
- **Flecha de Ullr:**
  - Cada 10.º toque que acierta (7.º en Divino) dispara una flecha de `daño final del toque × 3`.
  - Orden: toque → flecha → combo.
  - La flecha no llena el combo.
  - El contador pasa de un enemigo a otro y se pone a 0 al morir.
  - Si el toque ya mató, la flecha se suma al daño sobrante que recoge Thor; sin Thor, se pierde.
- **Ira de Thor:**
  - Al matar, el 50 % del daño sobrante (100 % en Divino) se guarda como carga.
  - La carga se aplica en el tick en que aparece el siguiente enemigo, con el evento `thor_hit`.
  - Cada muerte sustituye la carga anterior.
  - No encadena: el sobrante de un `thor_hit` se pierde.
  - No vuelve a aplicar el daño a jefes.
  - Pasa de una fase a otra y se borra al morir.
- **Aliento de Skadi:**
  - El golpe de combo congela al enemigo 20 ticks (30 en Divino).
  - Mientras está congelado, no avanza su ataque ni la campana del jefe. Un aviso de campana que ya ha empezado sigue corriendo, y la furia no se pausa.
  - Después queda inmune al hielo 40 ticks.
- **Hambre de Fenrir:**
  - El lobo dura ×2 (×2,5 en Divino).
  - Cada mordisco cura el 20 % del daño efectivo (30 % en Divino), con tope del 2 % de la vida máxima por mordisco (3 % en Divino).
- **Elección del efecto:** al caer una Saga su efecto se sortea. Los efectos que aún no están en el Salón pesan ×3.

## 7. Salón de Sagas (PR 2)
- Guarda cada efecto Saga descubierto y si también se descubrió en Divino.
- **Bonus permanente:** +5 % de daño por cada Saga distinta (+10 % si es Divino). Multiplica el daño de toque y el automático.
- **Al hacer la Siega** se puede elegir empezar con una Saga del Salón. Es una copia de nivel 1 de un objeto de su hueco con 4 atributos nuevos.

## 8. Invocaciones (PR 3)
- Cada invocación tiene un botón con recarga, y solo puede haber una activa de cada tipo.

| | Cuervos de Odín | Lobo |
|---|---|---|
| Escala con | daño de toque | daño automático |
| Golpes | 8 picotazos, uno cada 2 ticks, de `toque × 2,5` | 12 mordiscos, uno cada 5 ticks (60 ticks en total), de `auto × 1,5` |
| Recarga | 300 ticks | 250 ticks |

- **Nivel de habilidad:** es una mejora del ciclo, de las que se compran con oro: `× (1 + 0,1 × (nivel − 1))`.
- Se aplica el daño a jefes. No hay crítico ni robo de vida, salvo con Fenrir.
- **No llenan el combo** ni cuentan para Ullr.
- **Durante el spawn** se congelan y continúan con el enemigo siguiente. La recarga siempre corre.
- **Al morir** se cancelan las invocaciones activas; las recargas se mantienen.

## Guardado
- `SaveService.VERSION = 2`.
- Una partida v1 se carga sin el arco (se descarta `bow_pct`); el resto se conserva.
- Los objetos se guardan como diccionarios. Todos sus números son pequeños y van como float.
- Al cargar se descartan los objetos con hueco, rareza o atributo que las tablas actuales no conocen.

## Fuera del hito 2
- Elementos y resistencias.
- Conjuntos.
- Progreso sin conexión.
- Anuncios.
- Simulador.
- Arte final: el hito 2 sigue en gris, con rarezas por color.

## Decisiones (todas con la opción recomendada salvo las cuatro primeras, que eligió el autor)
1. **Primeras invocaciones:** cuervos y lobo (autor).
2. **Efectos Saga:** 4 en el hito 2 (autor).
3. **Salón:** bonus fijo por pieza (autor).
4. **Divino:** programado pero bloqueado (autor).
5. **Crítico:** no afecta a las invocaciones. Cuervos escalan con el toque y lobo con el automático. Skadi no pausa la furia. Thor no encadena y pasa el 50 %.
6. **Hallazgo:** solo afecta a la probabilidad de caída. Huecos con afinidad. Comparación por puntuación ponderada. Ascenso solo hasta Rúnico. Los materiales se pierden en la Siega. La Saga inicial es una copia de nivel 1.
7. **Topes:** se toman los más prudentes de los dos agentes (crítico 50 %, velocidad +100 %, esquiva 40 %). La armadura es una fracción de K en el nivel en que cae el objeto.

## Pendiente conocido
- `_crit_rng` y el `_rng` del loot se vuelven a sembrar con `rng_seed` en cada combate nuevo (al cargar y tras la Siega). Es determinista, pero se repite la secuencia. Hay que guardar el estado de los generadores cuando lleguen el progreso sin conexión y el simulador (hito 3).

## Riesgo principal
Los atributos escalan en lineal y la vida del enemigo en exponencial, así que el equipo puede sentirse poco relevante. Hay que mirarlo en la primera prueba jugando. La alternativa es `s = 1,06^(nivel−1)`.
