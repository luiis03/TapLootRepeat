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
| Protagonista | **La arquera** (jugadora) |
| Antagonista | **El espantapájaros**: un ser antiguo atado a los campos, un "guardián del grano" corrompido. Es **villano recurrente**: jefe al final de cada acto, cada vez más fuerte, y **jefe final** |

## 2. Mundo y narrativa

- **4 actos por estaciones:**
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
- **Toque + barra de combo:**
  - Cada toque inflige daño con un efecto pequeño, sin animar a la arquera.
  - Cada N toques se llena la barra de combo y se dispara un **ataque animado de verdad**.
  - La arquera también ataca sola, a su ritmo.
- **Respuesta al toque** (todo se puede desactivar):
  - Vibración.
  - **Números de daño pintados** a pincel, de color según el elemento.
  - **Temblor de cámara y pausa de impacto** en los golpes grandes.
- **El enemigo pega.** La arquera tiene vida y defensa, y puede morir.
- **3–4 habilidades activas** con tiempo de recarga, cada una con su animación pintada. Se pueden automatizar más adelante.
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
- **Muerte con castigo:** se **retroceden unas fases** (hasta el inicio de la zona) y se pierde el loot sin recoger.

### Clase y elementos
- **Solo arco**, con **escuelas elementales** (fuego, hielo, rayo, veneno…): mismas animaciones, distintos efectos visuales.
- **La escuela la define el equipo** (atributos, Sagas y conjuntos), al estilo Diablo. Se puede mezclar.

## 4. Loot y equipo

- **6 huecos:** arco, capucha/diadema, capa/torso, brazales, botas y amuleto.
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
  - **Ascender rareza:** fusión o materiales; conserva parte de los atributos.

## 5. Economía y progresión

- **Oro:** compra **mejoras del ciclo** que se pierden al reiniciar (daño de toque, ataque automático, vida, nivel de habilidades) y paga los **encantamientos**. Siempre hay que decidir entre mejorar atributos o equipo.
- **Estructura:** Actos → Zonas → Fases (unas 10 fases + jefe por zona). Los jefes de acto marcan el reinicio largo.
- **2 capas de reinicio:**

| Reinicio | Cuándo | Moneda | Uso |
|---|---|---|---|
| **La Siega** (corto, horas) | Cuando quiera el jugador, tras superar la primera zona del ciclo. El juego avisa cuando conviene | **Semillas de Yggdrasil** (crecen con la fase alcanzada) | Árbol de talentos |
| **El Solsticio** (largo, días o semanas) | Tras vencer a un jefe de acto | **Ascuas del Solsticio** | Desbloquea sistemas nuevos |

- **Al reiniciar:** el equipo y el inventario se pierden. Los objetos **Saga y Divino** descubiertos quedan en el **Salón de Sagas**, que da bonus permanentes y permite empezar con uno de ellos.
- **Talentos:** árbol **Yggdrasil** con ramas por estilo (toque, automático, elementos, loot, defensa).

## 6. Arte, interfaz y sonido

### Arte
- Estilo **de brocha**, mayormente estático. Se conservan las **proporciones alargadas** del concepto (unas 9–10 cabezas).
- **Animación mixta:**
  - Esqueleto 2D sutil para el reposo (respiración, capa y trenza al viento).
  - 2–4 poses pintadas por ataque, con zoom de cámara, destellos y partículas de pincel.
- **Producción: generación por IA.**
  - **Coherencia:** hoja de personaje (frente, perfil, poses) generada desde el concepto y **LoRA** entrenado de la arquera, de cada jefe y del estilo de brocha.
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
| Datos | Objetos, enemigos, atributos y jefes definidos en archivos de datos, no en el código *(por confirmar)* |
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

## Pendientes / próximas preguntas
- Fórmulas de daño y defensa, curvas de economía (oro, coste de mejoras, Semillas).
- Lista de atributos y catálogo de efectos Saga y conjuntos.
- Catálogo de jefes por acto y diseño detallado de sus mecánicas.
- Qué desbloquea cada Solsticio.
- Tamaño de N en la barra de combo y diseño de las 3–4 habilidades.
- Arquitectura del código del prototipo en Godot.
