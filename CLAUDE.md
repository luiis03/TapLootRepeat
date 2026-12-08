# Skörd: An Idle Saga — instrucciones para Claude

> **Primera sesión en un equipo nuevo:** si el hook de inicio dice **"ENTORNO SIN CONFIGURAR"**, ejecuta tú [`docs/BOOTSTRAP.md`](docs/BOOTSTRAP.md) antes de cualquier otra cosa, aunque el autor pida otra tarea (díselo en una línea). No le des guías de instalación: lo haces tú y solo le pides lo que exige su mano.

Juego para **móvil en vertical**: un "tap to riches" con loot estilo Diablo y reinicios idle, en un mundo de **folklore nórdico** pintado a brocha. Motor **Godot 4.7.2**, lenguaje **GDScript**. El autor **dirige y supervisa** (no programa); **Claude escribe el código y lo explica**.

## Lee primero
- `docs/GDD.md`: todas las decisiones de diseño. **Son decisiones cerradas:** no las cambies por tu cuenta; si algo choca, pregunta.
- `docs/TOOLING.md`: herramientas, plugins, skills, hooks y flujo de arte.
- `docs/BOOTSTRAP.md`: configuración automática del entorno (la ejecutas tú).
- `docs/art/concepto-maestro.png`: concepto de arte maestro.

## Cómo trabajar con el autor
- Habla y escribe la documentación en **español**. El código, los identificadores y los commits pueden ir en inglés.
- **Decisiones de diseño delegadas (autorizado por el autor):** Claude toma la opción recomendada sin preguntar, la registra en el GDD o en la spec y la resume al autor al terminar. Solo pregunta si una decisión cambiaría algo ya cerrado en el GDD de forma importante.
- Pasa cada decisión nueva al GDD (o al documento correspondiente) en la misma rama.

## Flujo de desarrollo
- **Una PR por funcionalidad.** La descripción va en español: qué hace, cómo probarlo (enlace a la versión web en GitHub Pages) y el resumen de la revisión.
- Antes de abrir la PR: tests en verde, **cobertura ≥ 80 %** en `src/core/` y `src/services/`, gdlint limpio y revisión con el plugin `code-review`.
- Las tareas e hitos van como **issues y milestones de GitHub**.
- **Fusión autónoma (autorizada por el autor):** Claude fusiona una PR sin preguntar cuando la CI está en verde y la revisión no deja problemas importantes. Lo que sigue necesitando al autor: probar jugando, visto bueno del arte final y cualquier gasto.

## Arquitectura (resumen; detalle en GDD §10)
- `src/core/`: lógica pura sin nodos ni dibujo. 100 % testeable. La usan el juego y el simulador.
- `src/game/`: escenas y presentación. `src/services/`: guardado, nube, anuncios, vibración. `src/i18n/`: ES/EN.
- **Pasos de tiempo fijos:** el juego en vivo, el progreso sin conexión y el simulador dan el mismo resultado.
- **Números enormes** (más de 1e308) con la clase propia `src/core/bignum.gd`.
- **Datos:** `balance/*.csv` (fuente de verdad) → `tools/csv_to_json.py` → `data/*.json`. **Nunca edites `data/*.json` a mano** (un hook lo bloquea).
- **Addons mínimos y justificados.** De momento solo GUT; AdMob y Play Games/Game Center llegan en la beta. No modifiques `addons/` (un hook lo bloquea).

## Privacidad (requisito del autor)
Se recogen los **datos mínimos**: solo el nombre de usuario (el que el jugador pone a la arquera) para las clasificaciones. Sin analítica invasiva. Los anuncios van en modo **no personalizado**. Cualquier dato nuevo requiere aprobación explícita del autor.

## Herramientas de Claude en este repo
- **Plugins** (se activan desde `.claude/settings.json`): `godot-prompter` (conocimiento de Godot) y `code-review`.
- **Agentes:** `economy-designer`, `systems-designer`, `art-director`.
- **Skills:** `/balance-check`, `/art-bible`, `/higgsfield-chrome`.
- **Hooks:**
  - Al iniciar sesión, comprueba el entorno.
  - Bloquea la edición de los datos generados y de los addons.
  - Ejecuta gdformat y gdlint al editar un `.gd`.
  - Antes de terminar, si cambió algún `.gd`, ejecuta los tests y la cobertura.
- **Arte:**
  - Higgsfield (personajes, con **Soul**) y Midjourney (escenarios, con `--sref`), manejados con **Claude in Chrome** en el navegador del autor y en su **plan ilimitado**.
  - **Nunca gastes créditos ni compres nada:** sigue la skill `higgsfield-chrome`.
- **Conectores:** Google Sheets (tablas de balance) y GitHub.

## Estado actual
- [x] Diseño (GDD) y herramientas definidas.
- [x] Hito 0: proyecto Godot, GUT, CI (lint + tests + cobertura + exportación web), `bignum.gd`, `csv_to_json.py` y cobertura propia (`tools/check_coverage.py`).
- [x] Hito 1: prototipo gris de combate (`Battle`, `Economy`, `Loot`, `SaveService`, pantalla gris jugable). Falta que el autor lo pruebe jugando.
- [x] Hito 2: Bucle Diablo (botín y equipo, Herrería, efectos Saga, Salón de Sagas, cuervos y lobo). Diseño en `docs/superpowers/specs/2026-12-08-hito-2-bucle-diablo-design.md`. Falta que el autor lo pruebe jugando.
- [x] Hito 3: Acto 1 completo (4 zonas y jefes con todas las mecánicas, el Espantapájaros, progreso sin conexión y simulador `tools/simulate.gd`). Falta que el autor lo pruebe jugando.
- [ ] **Siguiente: hito 4.** Prueba de arte (ver GDD §11).
- [ ] En paralelo al hito 1: `/art-bible` y el primer Soul de la arquera.
