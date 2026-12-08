# Skörd — Herramientas, plugins, skills, hooks y conectores

> Decisiones tomadas antes del hito 0. Lo que aquí figura como "instalar" se monta en la PR del hito 0 (o en una PR previa de herramientas), salvo lo que depende de que el autor lo active en claude.ai.

## 1. Herramientas de desarrollo

| Área | Herramienta | Notas |
|---|---|---|
| Motor | **Godot 4.7.2** (la última estable en diciembre de 2026), **fijada** | Fijada en el repo y en CI. Solo se actualiza con una PR dedicada |
| Lenguaje | **GDScript** con tipado estático | |
| Tests | **GUT 9.7.x** (Godot Unit Test) | Se ejecuta sin interfaz gráfica en CI. **Cobertura mínima: 80 %** sobre `src/core/` y `src/services/`. Se mide con `tools/check_coverage.py` (ver abajo) |
| Estilo | **gdtoolkit**: `gdformat` + `gdlint` | En CI y en hooks |
| CI | **GitHub Actions** | Lint → tests + cobertura → exportación web |
| Versiones de prueba | **GitHub Pages** | URL fija para `main` (raíz) y una por PR (`pr-N/`), publicadas en la rama `gh-pages`. Exportación web **sin hilos**: Pages no envía las cabeceras COOP/COEP |
| Datos | Hojas de cálculo → CSV en el repo → script → JSON | Ver conectores (Google Sheets) |

### Cobertura de GDScript (validado en el hito 0)
No hay herramienta madura y no queremos más addons, así que es propia: `tools/check_coverage.py` copia el proyecto a una carpeta temporal, inserta un contador antes de cada sentencia de las funciones de `src/core/` y `src/services/`, ejecuta GUT en la copia y calcula la **cobertura de líneas**. Muestra el porcentaje por archivo y las líneas sin cubrir, y falla por debajo del 80 %. No mide ramas dentro de una misma línea (`a if c else b`). Lo usan la CI y el hook `Stop`.

### Carpetas que Godot no importa
`art/`, `docs/`, `tools/` y `balance/` llevan un `.gdignore`. Sin él, Godot trataría los CSV como tablas de traducción.

## 2. Addons de Godot

**Filosofía: mínimos y justificados.** Solo lo imprescindible (tests, anuncios, plataforma). Todo lo demás es código propio y testeado.

| Necesidad | Decisión |
|---|---|
| Animación con esqueleto | **Skeleton2D nativo** (sin addon) |
| Anuncios | **AdMob** en modo no personalizado, **integrado en el hito de la beta**. En el prototipo, anuncios simulados |
| Nube y clasificaciones | **Google Play Games Services + Game Center** (plugins de plataforma). Sin servidor propio |
| Tests | GUT (único addon desde el hito 0) |

## 3. Claude Code: skills, agentes y plugins

Fuentes revisadas en GitHub (todas con licencia MIT):

| Fuente | Qué adoptamos | Cómo |
|---|---|---|
| [jame581/GodotPrompter](https://github.com/jame581/GodotPrompter) | **Plugin completo**: 59 skills de conocimiento de Godot 4.3–4.8 (guardado, UI responsive, móvil, exportación web, localización, tests, inventario…) y sus agentes | Se instala como plugin desde su marketplace, declarado en `.claude/settings.json` para que esté en todas las sesiones |
| [Donchitos/Claude-Code-Game-Studios](https://github.com/Donchitos/Claude-Code-Game-Studios) | **Solo piezas de diseño:** agentes `economy-designer` y `systems-designer`, skill `balance-check`, agente `art-director` y skill `art-bible` | Se copian a `.claude/agents/` y `.claude/skills/` **adaptados**: sin su `project.yaml` ni sus scripts internos, apuntando a nuestro `docs/GDD.md` y al español. Atribución MIT en cada archivo |
| [Simone-Tarantino/godot-superpowers](https://github.com/Simone-Tarantino/godot-superpowers) | **Scripts de hooks** (gdformat, gdlint al terminar, session-start) como base | Revisados línea a línea y adaptados. **No** se adoptan sus conectores (`npx -y` sin versión fija = riesgo de cadena de suministro) |
| [Roobyx/awesome-game-design](https://github.com/Roobyx/awesome-game-design) | Referencias de lectura (GDKeys, Machinations) para economía y progresión | Enlaces en el GDD |
| Descartado: htdt/godogen | — | Depende de claves de OpenAI o de una GPU local. No encaja con Higgsfield y Midjourney |

### Revisión de código
- **Plugin `code-review` oficial de Anthropic** antes de abrir cada PR. El resumen de lo encontrado va en la descripción de la PR.

## 4. Hooks del proyecto (`.claude/settings.json`)

| Hook | Evento | Qué hace | Base |
|---|---|---|---|
| Formatear al editar | `PostToolUse` (Edit/Write en `*.gd`) | `gdformat` + `gdlint` sobre el archivo editado | godot-superpowers (adaptado) |
| Proteger datos generados | `PreToolUse` (Edit/Write) | Bloquea la edición a mano de `data/*.json` (se generan desde CSV) y de `addons/` de terceros | Propio |
| Tests antes de terminar | `Stop` | Si hay cambios en `.gd`, ejecuta GUT y la cobertura. Avisa si algo falla o si la cobertura baja del 80 % | Propio, con la base de `stop-gdlint` |
| Preparar sesión | `SessionStart` | En sesiones en la nube, instala Godot sin interfaz (versión fijada) y gdtoolkit si faltan, e informa de las versiones | godot-superpowers (adaptado) |

## 5. Conectores (MCP)

| Conector | Uso | Estado |
|---|---|---|
| **Google Sheets** | Tablas de equilibrio: leer y escribir, y exportar a CSV en el repo | **Hay que conectarlo** en claude.ai → Conectores |
| **Higgsfield** | Arte y audio | Conectado aquí, pero **gasta créditos**. El uso ilimitado solo funciona desde el navegador (ver §6) |
| **GitHub Issues** | Tareas e hitos como issues y milestones, enlazados a las PR | Disponible vía `gh api` (REST). **Los tableros de GitHub Projects no** (necesitan GraphQL, que aquí está bloqueado) |

## 6. Flujo de arte

- **Dónde se trabaja:** en el **PC del autor (Windows)**, con Claude Code y **Claude in Chrome**. Claude maneja la web de Higgsfield y Midjourney con la sesión del autor y en su **plan ilimitado**. Procedimiento y reglas de seguridad (nunca gastar créditos ni comprar): skill [`higgsfield-chrome`](../.claude/skills/higgsfield-chrome/SKILL.md).
- **Personajes recurrentes** (arquera, espantapájaros, jefes): **Higgsfield con Soul** (personaje entrenado). Sustituye al LoRA del GDD.
- **Escenarios y fondos:** **Midjourney** con `--sref`.
- **Biblia de arte** (`docs/art/ART-BIBLE.md`): se crea con `/art-bible` antes de producir arte final.
- **Registro:** cada generación queda en `art/prompts.csv`. Lo descargado va a `art/incoming/` (ignorado por git) y lo elegido a `art/approved/`.
- **Preparación para Godot:** Claude recorta, separa piezas para Skeleton2D, nombra e integra.
