# TapLootRepeat — Documento de Diseño (GDD)

> Estado: **borrador vivo**. Se construye ronda a ronda a partir de preguntas de diseño.
> Concepto de arte maestro: arquera de trenza blanca con capa roja de espigas + espantapájaros de madera con campana y haz de trigo.

## 1. Visión

| Tema | Decisión |
|---|---|
| Género | Tap-to-Riches / Tap Titans × ARPG estilo Diablo, formato idle con reinicios |
| Plataforma | **Móvil en vertical** primero (Android/iOS); Steam con ventana vertical más adelante |
| Negocio | **Gratis con anuncios opcionales** (x2 loot, revivir, bonus offline). Opcional: compra única "quitar anuncios". Nada de pay-to-win |
| Duración | **Historia con final** (~40–60 h) y después **modo infinito por temporadas** con recompensas permanentes |
| Tono / mundo | **Folklore nórdico** (runas, Nueve Mundos, criaturas del folklore escandinavo) |
| Protagonista | **La arquera** (jugadora) |
| Antagonista | **El espantapájaros**: enemigo o jefe recurrente, posible antagonista principal |

## 2. Combate

- Dos combatientes quietos y enfrentados, de cuerpo entero.
- **Toque + barra de combo:**
  - Cada toque inflige daño con un efecto pequeño (número, chispa, temblor), sin animar a la arquera.
  - Cada N toques se llena la barra de combo y se dispara un **ataque animado de verdad**.
  - La arquera también ataca sola, a su ritmo.
- **El enemigo pega.** La arquera tiene vida y defensa, y puede morir.
- **3–4 habilidades activas** con tiempo de recarga, cada una con su animación pintada. Se pueden automatizar más adelante.
- **Activo frente a idle:** tocar rinde **×3–5** más que el automático. El juego avanza solo y hay progreso sin conexión (con un tope de horas).

### Dificultad
- **Muros de daño** que obligan a reiniciar.
- **Jefes con mecánicas:**
  - **Puntos débiles:** aparecen runas o zonas brillantes; tocarlas hace daño extra o rompe la armadura.
  - **Dejar de tocar:** el jefe se protege (escudo, espinas, reflejo) y tocar entonces te daña.
  - **Aviso y respuesta:** una campana o un grito anuncian un golpe fuerte; hay que responder en la ventana justa.
  - **Fases y esbirros:** el jefe cambia de pose o fase, invoca esbirros o se cura.
- **Muerte con castigo:** se **retroceden unas fases** (hasta el inicio de la zona) y se pierde el loot sin recoger.

### Clase y elementos
- **Solo arco**, con **escuelas elementales** (fuego, hielo, rayo, veneno...): mismas animaciones, distintos efectos visuales.
- **La escuela la define el equipo** (atributos y legendarios), al estilo Diablo. Se puede mezclar.

## 3. Loot y equipo

- **6 huecos:** arco, capucha/diadema, capa/torso, brazales, botas y amuleto.
- **Rarezas con nombres nórdicos:** Tosco → Tallado → Rúnico → Saga → Divino. *(Por definir: desde qué rareza hay efectos únicos.)*
- **Encantar con monedas:**
  - **Reforjar un atributo:** se vuelve a tirar uno y el resto queda bloqueado.
  - **Ascender rareza:** fusión o materiales; conserva parte de los atributos.

## 4. Progresión y reinicios

- **Estructura:** Actos → Zonas → Fases (unas 10 fases + jefe por zona). Los jefes de acto marcan el reinicio largo.
- **2 capas de reinicio:**
  - **Corto** (horas): da moneda de prestigio para el árbol de talentos.
  - **Largo** (días o semanas, tras un jefe de acto): desbloquea sistemas nuevos.
- **Al reiniciar:** el equipo y el inventario se pierden. Los objetos **Saga y Divino** descubiertos quedan en el **Salón de Sagas**, que da bonus permanentes y permite empezar con uno de ellos.
- **Talentos:** árbol **Yggdrasil** con ramas por estilo (toque, automático, elementos, loot, defensa).

## 5. Arte

- Estilo **de brocha**, mayormente estático. Se conservan las **proporciones alargadas** del concepto (unas 9–10 cabezas).
- **Animación mixta:**
  - Esqueleto 2D sutil para el reposo (respiración, capa y trenza al viento).
  - 2–4 poses pintadas por ataque, con zoom de cámara, destellos y partículas de pincel.
- **Producción: generación por IA**. Hace falta un proceso de coherencia de personaje (ver Pendientes).
- **Composición:** arquera a la izquierda y enemigo a la derecha, de cuerpo entero, en el ~60 % superior de la pantalla. La interfaz va abajo en pestañas.

## 6. Tecnología
*(Pendiente)*

## 7. Producción
*(Pendiente)*

## Pendientes / próximas preguntas
- Sonido y música.
- Motor, números grandes, datos, partidas guardadas, idiomas.
- Equipo, plazos, primer hito (vertical slice).
- Detalle de las temporadas del modo infinito.
- Proceso de IA para mantener coherentes a los personajes y separar las piezas para el esqueleto.
- ¿Se puede morir estando sin conexión?
- Fórmulas de daño, curvas de economía, lista de atributos, catálogo de jefes.
