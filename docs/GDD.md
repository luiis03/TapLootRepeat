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
| Temporadas | **Personaje de temporada:** cada ~6–8 semanas se empieza una arquera nueva con una regla especial (p. ej. "los críticos congelan"). Al acabar, sus Sagas y recompensas pasan a la cuenta principal |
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
- **Sin conexión:** la arquera repite la fase más alta que supera con seguridad. Gana oro, experiencia y algo de loot, pero **no avanza ni muere**. Los jefes nunca se hacen sin conexión.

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
- **Producción: generación por IA.**
  - **Coherencia:** hoja de personaje (frente, perfil, poses) generada desde el concepto y **LoRA** entrenado de la arquera, de cada jefe y del estilo de brocha.
  - Las poses se generan con las piezas separables (brazos, capa, trenza) para montar el esqueleto.
- **Composición:** arquera a la izquierda y enemigo a la derecha, de cuerpo entero, en el ~60 % superior de la pantalla. La interfaz va abajo en pestañas.

## 5b. Sonido
- **Folk nórdico:** nyckelharpa, tambores de marco, cantos *kulning*, cuerno. Atmósfera ritual que sube de intensidad en los jefes.
- La **campana del espantapájaros** sirve como motivo musical y como aviso de sus golpes.

## 6. Tecnología

| Tema | Decisión |
|---|---|
| Motor | **Godot 4** |
| Lenguaje | **GDScript** con tipado estático |
| Números | Clase propia de **números enormes** (mantisa y exponente, sin límite) con sufijos K/M/B/T/aa/ab… y opción de notación científica |
| Datos | Objetos, enemigos, atributos y jefes definidos en archivos de datos, no en el código *(por confirmar)* |
| Guardado | Local + **copia en la nube** (Google Play Games / Game Center) + **clasificaciones de temporada** |
| Privacidad | **Datos mínimos:** solo un nombre de usuario (y el identificador técnico imprescindible) para las clasificaciones. Sin analítica invasiva ni perfiles de usuario. Los anuncios se configuran en modo no personalizado |
| Idiomas | **Español + inglés** desde el día 1, con todos los textos en tablas de traducción |

## 7. Producción

- **Equipo:** el autor dirige y supervisa (no programa, pero tiene conocimientos); **Claude escribe el código** y lo explica.
- **Arte y música:** generados con IA.
- **Hito 1: prototipo gris de combate.**
  - Arte provisional: el concepto recortado.
  - Toque, combo y ataque automático; un enemigo que pega.
  - Una zona con un jefe que tenga una mecánica.
  - Loot básico y un reinicio.
  - **Objetivo:** comprobar que es divertido antes de producir arte.
- **Estrategia de lanzamiento:** **acceso anticipado o beta abierta pronto**, en cuanto el bucle sea divertido, y crecer con la comunidad.

## Pendientes / próximas preguntas
- Fórmulas de daño, curvas de economía, lista de atributos, catálogo de jefes.
