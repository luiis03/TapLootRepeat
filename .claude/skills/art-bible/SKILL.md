---
name: art-bible
description: "Crea o completa la biblia de arte de Skörd (docs/art/ART-BIBLE.md): identidad visual, ambiente, formas, color, personajes, escenarios, interfaz, estándares de assets para Godot y guía de generación con IA. Ejecútalo antes de producir arte final."
argument-hint: "[completa|nucleo|assets|ia|continuar]"
user-invocable: true
---

<!-- Adaptado de Claude-Code-Game-Studios (MIT, (c) 2026 Donchitos). Ver docs/THIRD_PARTY.md -->

# Biblia de arte

Destino: `docs/art/ART-BIBLE.md`. Es la fuente de verdad visual: **ningún asset final se produce sin ella**.

## 0. Contexto
Lee estas fuentes:
- `docs/GDD.md`: secciones 1 (visión), 2 (mundo) y 6 (arte, interfaz y sonido).
- `docs/TOOLING.md` §6: flujo de arte.
- La imagen `docs/art/concepto-maestro.png`: estilo de brocha, proporciones de unas 9–10 cabezas, la arquera de capa roja con espigas y el espantapájaros con campana y trigo.

**Si la biblia ya existe**, no la leas entera. Lista los encabezados (`^## `) y los marcadores `[Por diseñar]` con Grep, construye una tabla con el estado de cada sección (Completa, Vacía o Pendiente) y trabaja **solo** las incompletas.

## 1. Alcance
Pregunta al autor qué hacer hoy:
- **completa:** las 10 secciones (recomendado antes de la prueba de arte del hito 4).
- **nucleo:** secciones 1–4.
- **assets:** solo la 9.
- **ia:** solo la 10.
- **continuar:** rellenar lo que falte.

Pide también referencias visuales (juegos, ilustradores, películas), como texto libre.

## 2. Secciones
Para las secciones 1–4 y la 10, delega el borrador en el agente `art-director`. Las secciones 2–4 van en **una sola** llamada, porque ambiente, formas y color dependen entre sí. Presenta **cada sección por separado** con estas opciones:
- **[A]** Aprobar y escribir en `docs/art/ART-BIBLE.md`.
- **[B]** Revisar.
- **[C]** Lo describo yo.

Ninguna sección se escribe sin su aprobación.

1. **Identidad visual:** una regla visual de una línea y 2–3 principios, cada uno con su prueba de decisión ("si dudas entre X e Y, elige…").
2. **Ambiente por estado de juego:**
   - Estados: combate normal, jefe, furia, muerte, Siega, Solsticio, viñeta narrativa y menús.
   - Para cada uno: emoción, luz, temperatura de color y 3–5 adjetivos.
   - Y por estación: otoño, invierno, primavera podrida y solsticio.
3. **Lenguaje de formas:**
   - Siluetas alargadas y legibles en miniatura en un móvil vertical.
   - Rasgo distintivo por arquetipo (arquera, espantapájaros, draugr, troll, nøkken, huldra…).
   - Formas propias de la interfaz.
4. **Sistema de color:**
   - Paleta del mundo (5–7 colores con su papel).
   - Significados (rareza Tosco → Divino, elementos, daño y curación).
   - **Paleta de la interfaz**, distinta de la del mundo.
   - Refuerzos para daltonismo.
5. **Personajes:**
   - Proporciones.
   - Poses: reposo y 2–4 poses por ataque, más las invocaciones de espíritus.
   - Expresividad.
   - Variantes de enemigo: élite, campeón y corrupto, con cambios de color, elemento y accesorios.
6. **Escenarios:**
   - Fondos por estación y zona.
   - Densidad que no compita con los combatientes.
   - Narrativa visual.
7. **Interfaz:**
   - La capa de la arquera como fondo, con trazo de brocha y otra paleta.
   - Las 5 pestañas.
   - Números de daño pintados.
   - Legibilidad con una mano.
8. **Efectos y animación:**
   - Partículas de pincel.
   - Destellos, temblor de cámara y pausa de impacto.
   - Movimientos sutiles del esqueleto (respiración, capa, trenza).
9. **Estándares de assets para Godot:**
   - Resoluciones, PNG con transparencia y convención de nombres (`[categoria]_[nombre]_[variante]_[pieza].png`).
   - Separación en piezas para Skeleton2D, con pivotes.
   - Carpetas (`art/` para originales y `assets/` para lo importado).
   - Presupuesto de memoria para móvil.
10. **Guía de generación con IA:**
    - **Personajes recurrentes:** Higgsfield con **Soul** (personaje entrenado). Documenta el nombre del Soul, las imágenes de entrenamiento y los ajustes.
    - **Escenarios:** Midjourney con `--sref` (código o imagen de estilo) y los parámetros fijos.
    - **Plantilla de prompt base** (en inglés) con el bloque de estilo invariable, más una plantilla por tipo de asset.
    - **Registro de cada generación** en `art/prompts.csv`: asset, herramienta, prompt, referencia, semilla, fecha y elegida (sí/no).
    - **Limpieza posterior:** quitar el fondo, recortar, separar piezas y corregir la paleta.

## 3. Cierre
Al terminar, resume:
- Qué secciones están completas y cuáles quedan.
- Si la biblia ya permite generar arte final (como mínimo las secciones 1–4, 9 y 10).
