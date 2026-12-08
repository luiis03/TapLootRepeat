# Skörd: An Idle Saga — Documento de Diseño (GDD)

> Estado: **borrador vivo**. Se construye ronda a ronda a partir de preguntas de diseño.
> Repositorio / nombre de trabajo: TapLootRepeat.
> Concepto de arte maestro: [`docs/art/concepto-maestro.png`](art/concepto-maestro.png). Muestra a la arquera de trenza blanca con capa roja de espigas y al espantapájaros de madera con campana y haz de trigo.

## 1. Visión

| Tema | Decisión |
|---|---|
| Título | **Skörd: An Idle Saga** ("skörd" = cosecha en sueco) |
| Género | Tap-to-Riches / Tap Titans × ARPG estilo Diablo, formato idle con reinicios |
| Plataforma | **Móvil en vertical** primero (Android/iOS); Steam con ventana vertical más adelante |
| Negocio | **Gratis con anuncios opcionales** (ver §8). Opcional: compra única "quitar anuncios". Nada de pay-to-win |
| Duración | **Historia con final** (~40–60 h) y después **modo infinito por temporadas** |
| Temporadas | **Personaje de temporada:** cada ~6–8 semanas se empieza una arquera nueva con una regla especial (p. ej. "los críticos congelan"). Al acabar, sus Sagas y recompensas pasan a la cuenta principal |
| Tono / mundo | **Folklore nórdico** |
| Protagonista | **La arquera** (jugadora). **El jugador le pone nombre** al empezar, y ese nombre es el que sale en las clasificaciones |
| Antagonista | **El espantapájaros**: un ser antiguo atado a los campos, un "guardián del grano" corrompido. Es **villano recurrente**: jefe al final de cada acto, cada vez más fuerte, y **jefe final** |

## 2. Mundo y narrativa

- **4 actos por estaciones, con 4 zonas por acto** (16 zonas y unos 20 jefes en total). El jefe de la 4.ª zona de cada acto es el espantapájaros.
  1. **Otoño:** campos de cosecha y aldea.
  2. **Invierno:** bosques helados, draugr.
  3. **Primavera podrida:** pantanos, nøkken.
  4. **Solsticio de verano:** el ritual final.
- **Cómo se cuenta:**
  - **Viñetas pintadas** con texto breve al vencer jefes y al reiniciar.
  - **Piedras rúnicas** coleccionables con el lore.
  - Respeta el ritmo idle.
- **Enemigos:** unos **6–8 enemigos base por acto** (draugr, troll, nøkken, huldra…). Cada uno tiene **variantes** de color, elemento y accesorios (élite, campeón, corrupto). En total, unas 30 ilustraciones más los jefes.

## 3. Combate

- **Combate 1 contra 1:** dos combatientes quietos y enfrentados, de cuerpo entero.
- **Ritmo:** cada fase tiene **5–10 enemigos** que entran uno tras otro (2–5 s cada uno). Después viene el jefe de zona (30 s o más).
- **Zona de toque:** cualquier punto de la zona de combate (mitad superior). Acertar en los puntos débiles de los jefes da daño extra. Se puede jugar con una mano o con varios dedos.
- **Toque + barra de combo:**
  - Cada toque inflige daño con un efecto pequeño, sin animar a la arquera.
  - La barra se llena con **unos 20 toques** (menos con talentos) y **se vacía poco a poco** si dejas de tocar.
  - Al llenarse, dispara un **ataque animado de verdad**.
  - La arquera también ataca sola, a su ritmo.
- **Respuesta al toque** (todo se puede desactivar):
  - Vibración.
  - **Números de daño pintados** a pincel, de color según el elemento.
  - **Temblor de cámara y pausa de impacto** en los golpes grandes.
- **El enemigo pega.** La arquera puede morir.
- **Defensa:**
  - Atributos pasivos: vida, armadura, esquiva y regeneración.
  - Una **defensa activa** (un espíritu protector) para bloquear los golpes anunciados de los jefes.
- **3–4 habilidades activas** con tiempo de recarga, que **invocan espíritus nórdicos** (cuervos de Odín, lobo, valquiria, espíritu protector).
  - Cada invocación tiene su animación pintada y su elemento sigue la escuela del equipo.
  - Se pueden automatizar tras un Solsticio.
- **Activo frente a idle:** tocar rinde **×3–5** más que el automático. El juego avanza solo.
- **Sin conexión:**
  - La arquera repite la fase más alta que supera con seguridad: gana oro, experiencia y algo de loot.
  - **No avanza ni muere.** Los jefes nunca se hacen sin conexión.
  - Hay un tope de horas, ampliable con anuncios.

### Dificultad
- **Muros de daño** que obligan a reiniciar.
- **Jefes con mecánicas** (todas disponibles para el diseño de jefes):
  - **Puntos débiles:** aparecen runas o zonas brillantes; tocarlas hace daño extra o rompe la armadura.
  - **Dejar de tocar:** el jefe se protege (escudo, espinas, reflejo) y tocar entonces te daña.
  - **Aviso y respuesta:** la campana o un grito anuncian un golpe fuerte; hay que responder en la ventana justa.
  - **Fases y esbirros:** el jefe cambia de pose o fase, invoca esbirros o se cura.
- **Furia de los jefes:** pasados X segundos, el jefe se enfurece y pega más y más rápido hasta matarte. Es un temporizador "blando".
- **Muerte con castigo:** se **retroceden unas fases** (hasta el inicio de la zona) y se pierde el loot sin recoger.

### Clase y elementos
- **Solo arco**, con **escuelas elementales** (fuego, hielo, rayo, veneno…): mismas animaciones, distintos efectos visuales.
- **La escuela la define el equipo** (atributos, Sagas y conjuntos), al estilo Diablo. Se puede mezclar.

## 4. Loot y equipo

- **6 huecos:** arco, capucha/diadema, capa/torso, brazales, botas y amuleto.
- **Familias de atributos:**
  - **Ofensivos:** daño de toque, daño automático, probabilidad y daño de crítico, velocidad de ataque, daño elemental, daño a jefes.
  - **Defensivos:** vida, armadura, esquiva, regeneración, resistencias elementales, robo de vida.
  - **Utilidad:** oro extra, hallazgo de objetos, más Semillas en la Siega, ganancia sin conexión.
- **Inventario:**
  - Unos **40 huecos**, ampliables.
  - **Desguace automático** por rareza.
  - Flecha verde o roja que compara cada objeto con el equipado.
- **Caída del loot:** cada enemigo tiene una probabilidad de soltar objeto (sube con "hallazgo de objetos"). Los jefes siempre sueltan 1–3 objetos con una rareza mínima garantizada.
- **Rarezas con nombres nórdicos:**

| Rareza | Contenido |
|---|---|
| Tosco | 1–2 atributos |
| Tallado | 3 atributos |
| Rúnico | 4 atributos |
| **Saga** | 4 atributos + **1 efecto único** que cambia la forma de jugar |
| **Divino** | Saga mejorado: 2 efectos o el efecto ampliado |

- **Conjuntos por dioses o clanes:** p. ej. "Legado de Skadi" (hielo) y "Furia de Surt" (fuego). Son 3–4 piezas Saga con bonus a las 2 y a las 4 piezas.
- **Encantar** (se paga con oro):
  - **Reforjar un atributo:** se vuelve a tirar uno y el resto queda bloqueado.
  - **Ascender rareza:** cuesta **materiales de desguace** (por rareza) más oro y añade un atributo nuevo.

## 5. Economía y progresión

- **Oro:** compra **mejoras del ciclo** que se pierden al reiniciar (daño de toque, ataque automático, vida, nivel de habilidades) y paga los **encantamientos**. Siempre hay que decidir entre mejorar atributos o equipo.
- **Estructura:** Actos → Zonas → Fases (unas 10 fases + jefe por zona). Los jefes de acto marcan el reinicio largo.
- **2 capas de reinicio:**

| Reinicio | Cuándo | Moneda | Uso |
|---|---|---|---|
| **La Siega** (corto, horas) | Cuando quiera el jugador, tras superar la primera zona del ciclo. El juego avisa cuando conviene | **Semillas de Yggdrasil** (crecen con la fase alcanzada) | Árbol de talentos |
| **El Solsticio** (largo, días o semanas) | Tras vencer a un jefe de acto | **Ascuas del Solsticio** | Desbloquea sistemas nuevos: **conjuntos y rareza Divino**, **automatizaciones** (auto-habilidades, auto-Siega, desguace avanzado) y **nuevas ramas de Yggdrasil** |

- **Ritmo:** la **primera Siega llega a los 20–30 min**, para enseñar el sistema. Los ciclos siguientes duran **1–3 h** de juego activo y se alargan según se avanza.
- **Al reiniciar:** el equipo y el inventario se pierden. Los objetos **Saga y Divino** descubiertos quedan en el **Salón de Sagas**, que da bonus permanentes y permite empezar con uno de ellos.
- **Talentos:** árbol **Yggdrasil** con ramas por estilo (toque, automático, elementos, loot, defensa).

## 6. Arte, interfaz y sonido

### Arte
- Estilo **de brocha**, mayormente estático. Se conservan las **proporciones alargadas** del concepto (unas 9–10 cabezas).
- **Animación mixta:**
  - Esqueleto 2D sutil para el reposo (respiración, capa y trenza al viento).
  - 2–4 poses pintadas por ataque, con zoom de cámara, destellos y partículas de pincel.
- **Producción: generación por IA.**
  - **Coherencia:** hoja de personaje (frente, perfil, poses) generada desde el concepto y **personaje entrenado en Higgsfield (Soul)** para la arquera y los jefes. Los escenarios se hacen en **Midjourney** con referencias de estilo. Ver [`TOOLING.md`](TOOLING.md).
  - Las poses se generan con las piezas separables (brazos, capa, trenza) para montar el esqueleto.
- **Composición:** arquera a la izquierda y enemigo a la derecha, de cuerpo entero, en el ~60 % superior de la pantalla.

### Interfaz
- **5 pestañas fijas** abajo:
  1. Mejoras (oro)
  2. Equipo/Inventario
  3. Herrería (reforjar y ascender)
  4. Yggdrasil
  5. Salón de Sagas/Menú
- Las habilidades van en una fila sobre las pestañas. El combate está siempre visible arriba.
- **Estilo:** la **capa de la arquera** como fondo de la interfaz, pintada a brocha igual que el juego pero con **otra paleta**, para que la interfaz se distinga de la escena.

### Sonido
- **Folk nórdico:** nyckelharpa, tambores de marco, cantos *kulning*, cuerno. Atmósfera ritual que sube de intensidad en los jefes.
- La **campana del espantapájaros** sirve como motivo musical y como aviso de sus golpes.

## 7. Tecnología

| Tema | Decisión |
|---|---|
| Motor | **Godot 4** |
| Lenguaje | **GDScript** con tipado estático |
| Números | Clase propia de **números enormes** (mantisa y exponente, sin límite) con sufijos K/M/B/T/aa/ab… y opción de notación científica |
| Datos | **Hojas de cálculo (CSV) → script → JSON** que carga el juego. Se equilibra sin tocar código |
| Pruebas | **Tests automáticos con un mínimo del 80 % de cobertura** y un **simulador de equilibrio** sin gráficos que juega unas 60 h en segundos |
| Revisión | **Una PR por funcionalidad**, explicada en español y con instrucciones para probarla. El autor aprueba |
| Versiones de prueba | **Exportación web** jugable en el navegador para cada avance. El proyecto también se puede abrir en Godot |
| Anti-trampas | **Validación básica** (progreso imposible para el tiempo jugado, saltos de récord) y opción de reportar. Sin recoger más datos |
| Guardado | Local + **copia en la nube** (Google Play Games / Game Center) + **clasificaciones de temporada** |
| Privacidad | **Datos mínimos:** solo un nombre de usuario (y el identificador técnico imprescindible) para las clasificaciones. Sin analítica invasiva ni perfiles de usuario. Los anuncios se configuran en modo no personalizado |
| Idiomas | **Español + inglés** desde el día 1, con todos los textos en tablas de traducción |

## 8. Anuncios (todos opcionales)

- **×2 a lo ganado sin conexión** al volver.
- **Bendición temporal** de 15–30 min: ×2 oro, más hallazgo de objetos o más daño.
- **Cofre extra** tras un jefe o una **reforja gratuita** (con límite diario).
- **Más horas de tope** para el progreso sin conexión.
- **Auto-toque temporal:** toques automáticos más rápidos sin pulsar. **Pulsar sigue rindiendo más.**

## 9. Producción

- **Equipo:** el autor dirige y supervisa (no programa, pero tiene conocimientos); **Claude escribe el código** y lo explica.
- **Arte y música:** generados con IA.
- **Hito 1: prototipo gris de combate.**
  - Arte provisional: el concepto recortado.
  - Toque, combo y ataque automático; un enemigo que pega.
  - Una zona con un jefe que tenga una mecánica.
  - Loot básico y una Siega.
  - **Objetivo:** comprobar que es divertido antes de producir arte.
- **Estrategia de lanzamiento:** **acceso anticipado o beta abierta pronto**, en cuanto el bucle sea divertido, y crecer con la comunidad.

## 10. Arquitectura del código (propuesta)

```
project.godot
data/                 # JSON generado desde las hojas de cálculo (no editar a mano)
balance/              # CSV de las hojas de cálculo (fuente de verdad del equilibrio)
tools/                # scripts: csv→json, simulador de equilibrio sin gráficos
src/
  core/               # lógica pura, sin nodos ni dibujo → 100 % testeable
    bignum.gd         # números enormes (mantisa y exponente)
    combat/           # bucle de combate, combo, furia, mecánicas de jefe
    loot/             # generación de objetos, atributos, rarezas, desguace
    economy/          # oro, costes de mejoras, Siega y Solsticio
    progression/      # actos, zonas, fases, Yggdrasil, Salón de Sagas
    offline.gd        # cálculo del progreso sin conexión
  game/               # escenas y nodos: presentación del estado de core/
    battle/           # combatientes, esqueleto 2D, poses, efectos, números pintados
    ui/               # las 5 pestañas
  services/           # guardado local, nube, clasificaciones, anuncios, vibración
  i18n/               # tablas de traducción ES/EN
tests/                # tests unitarios (GUT) + medición de cobertura
```

- **Regla de oro:** la lógica de juego vive en `core/` y no conoce Godot ni la pantalla. Por eso se puede testear al 80 % o más y el simulador de equilibrio usa exactamente el mismo código que el juego.
- **Tiempo fijo:** el combate avanza en pasos de tiempo fijos. Así el progreso sin conexión y el simulador reproducen lo mismo que el juego en vivo.
- **Guardado:** JSON versionado con migraciones. Copia en la nube mediante los servicios de cada plataforma, sin servidor propio.

## 11. Hitos

| # | Hito | Contenido |
|---|---|---|
| 0 | Base | Proyecto Godot, CI (tests + cobertura + exportación web), números enormes, CSV → JSON |
| 1 | **Prototipo gris de combate** (hecho; falta probarlo jugando) | Toque, combo con decaimiento y ataque automático; enemigo que pega; 1 zona de 10 fases; 1 jefe con una mecánica y furia; loot básico; mejoras con oro; 1 Siega y Yggdrasil mínimo |
| 2 | Bucle Diablo (hecho; falta probarlo jugando) | 6 huecos, 5 rarezas, atributos, desguace, reforja, ascenso, Salón de Sagas, primeras 2 invocaciones |
| 3 | Acto 1 completo (hecho; falta probarlo jugando) | 4 zonas, jefes con todas las mecánicas, el espantapájaros, progreso sin conexión, simulador de equilibrio |
| 4 | Prueba de arte | LoRA de la arquera y el espantapájaros, esqueleto y poses, interfaz con la capa, sonido |
| 5 | **Beta abierta** | Acto 1 pulido, guardado en la nube, anuncios opcionales, ES/EN |
| 6+ | Actos 2–4, Solsticio, temporadas | Contenido en actualizaciones con la comunidad |

## Fórmulas del prototipo (hito 1)

Los valores viven en `balance/*.csv` (fuente de verdad); aquí solo la forma de cada fórmula. Detalle y justificación en `docs/superpowers/specs/2026-12-08-hito-1-prototipo-combate-design.md`.

| Qué | Fórmula | Valores en |
|---|---|---|
| Vida, daño y oro del enemigo | base × crecimiento^(fase − 1) | `params.csv` (`enemy_*`) |
| Enemigos por fase | min(5 + fase / 2, 10) | código (`Balance.enemies_in_phase`) |
| Jefe (tras las fases 10, 20…) | vida y oro del enemigo de su fase × el de su zona (×12/×10 en la zona 1) | `zones.csv` |
| Daño de toque y automático | (base + mejoras) × (1 + equipo %) × (1 + talento) × Salón | `params.csv`, `upgrades.csv`, `talents.csv` |
| Efecto de una mejora (hito 3) | por_nivel × nivel × 2^⌊nivel / 12⌋ en toque, automático y vida | `upgrades.csv`, `params.csv` (`upgrade_milestone_*`) |
| Coste de mejora | base × crecimiento^nivel (×1,14 en toque, automático y vida) | `upgrades.csv` |
| Combo | 20 toques → golpe ×10; decae 4 toques/s tras 1 s sin tocar | `params.csv` (`combo_*`) |
| Campana, espíritu y furia | cada 8 s, aviso 1,5 s, golpe 40 % de la vida; recarga 5 s; furia desde 30 s, ×1,5 daño y ×0,85 intervalo cada 5 s | `params.csv` |
| Loot (arco) | 8 % por enemigo (jefe siempre); (5–15) % × (1 + 0,2·(fase − 1)) | `params.csv` (`loot_*`) |
| Semillas de la Siega | ⌊fase_máx_ciclo² / 10⌋ | código (`Balance.seeds_for`) |

## Decisiones del hito 2
Detalle completo, fórmulas y valores en `docs/superpowers/specs/2026-12-08-hito-2-bucle-diablo-design.md`; los números viven en `balance/rarities.csv`, `balance/stats.csv` y `params.csv`.
- **Primeras invocaciones:** cuervos de Odín (ráfaga, escalan con el toque) y lobo (sostenido, escala con el automático).
- **Efectos Saga del hito 2:** Flecha de Ullr, Ira de Thor, Aliento de Skadi y Hambre de Fenrir; Divino es la versión ampliada.
- **Salón de Sagas:** +5 % de daño por cada Saga distinta (+10 % Divino); en la Siega se puede empezar con una copia de nivel 1.
- **Divino:** programado pero bloqueado hasta el Solsticio.
- **Atributos:** cada hueco tiene su lista. El hallazgo solo sube la probabilidad de caída (tope 20 %). Topes: crítico 50 %, velocidad +100 %, esquiva 40 %, armadura 75 % de reducción.
- **Armadura:** reducción `a/(1+a)`, con `a` relativo a la fase en que cayó la pieza; el equipo viejo pierde valor al avanzar.
- **Jefes:** sueltan 1–3 objetos desde Tallado; el primer jefe garantiza un Rúnico, y tras 12 jefes sin Saga llega una.
- **Desguace:** da Astillas, Vetas y Polvo rúnico (no oro). El ascenso llega solo hasta Rúnico. Los materiales se pierden en la Siega.

## Decisiones del hito 3
Detalle en `docs/superpowers/specs/2026-12-08-hito-3-acto-1-design.md`; números en `balance/zones.csv` y `params.csv`.
- **Acto 1 (Otoño):**

  | Zona | Jefe | Mecánicas |
  |---|---|---|
  | Campos de cosecha | Macho del Grano | campana |
  | La aldea | Tomte furioso | campana + puntos débiles |
  | Linde del bosque | Huldra | espinas + segunda fase con curación |
  | Granero viejo | **El Espantapájaros** | las cuatro |

- **Puntos débiles:** una runa en cabeza, pecho o piernas; tocarla hace ×5.
- **Espinas:** tocar durante las espinas daña a la arquera, pero el automático sigue.
- **Segunda fase:** por debajo del 50 % de vida, el jefe se cura un 1 % por segundo.
- **Tras la fase 40:** las zonas se repiten en ciclo hasta el Acto 2. Vencer al Espantapájaros celebra el fin del acto; el Solsticio llegará más adelante.
- **Sin conexión:**
  - Repite la fase más alta superada con seguridad, con un tope de 8 h.
  - Se calcula con 60 s de combate real escalados al tiempo de ausencia.
  - Da la mitad del botín, con un máximo de 20 objetos. Nunca hay jefes ni muertes.
- **Azar guardado:** la partida guarda el estado de los generadores del botín, los críticos y la Herrería (guardado v3).
- **Ajuste con el simulador** (`reports/simulacion.md`):
  - Antes, las mejoras lineales chocaban con la vida exponencial de los enemigos y el bot se atascaba en la fase 16–18 durante horas.
  - Ahora, las mejoras de toque, automático y vida **duplican su efecto cada 12 niveles** y su coste crece ×1,14 (antes ×1,15).
  - Los talentos de Yggdrasil llegan hasta el nivel 100 (antes 5) y su efecto por nivel sigue igual.
  - Resultado con el bot (5 toques/s):
    - primera Siega hacia el minuto 30, en la fase 30;
    - ciclos de 30–45 min;
    - Acto 1 superado a las ~3,3 h;
    - récord en la fase 48 a las 12 h.

## Pendientes / próximas preguntas
- Fórmulas de defensa y curvas de economía a largo plazo (más allá del prototipo).
- Catálogo de efectos Saga más allá de los 4 del hito 2, y conjuntos.
- Catálogo de jefes por acto y diseño detallado de sus mecánicas.
- Nombres y efectos concretos de los espíritus invocables.
