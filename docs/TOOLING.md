# Skörd — Herramientas, plugins, skills, hooks y conectores

> Decisiones tomadas antes del hito 0. Lo que aquí figura como "instalar" se monta en la PR del hito 0 (o en una PR previa de herramientas), salvo lo que depende de que el autor lo active en claude.ai.

## 1. Herramientas de desarrollo

| Área | Herramienta | Notas |
|---|---|---|
| Motor | **Godot 4.x**: la última estable al empezar, **fijada** | Fijada en el repo y en CI. Solo se actualiza con una PR dedicada |
| Lenguaje | **GDScript** con tipado estático | |
| Tests | **GUT** (Godot Unit Test) | Se ejecuta sin interfaz gráfica en CI. **Cobertura mínima: 80 %** sobre `src/core/` y `src/services/`. Cómo medirla en GDScript se valida en el hito 0 (no hay una herramienta tan madura como en otros lenguajes) |
| Estilo | **gdtoolkit**: `gdformat` + `gdlint` | En CI y en hooks |
| CI | **GitHub Actions** | Lint → tests + cobertura → exportación web |
| Versiones de prueba | **GitHub Pages** | URL fija para `main` y una URL por PR |
| Datos | Hojas de cálculo → CSV en el repo → script → JSON | Ver conectores (Google Sheets) |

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

- **Personajes recurrentes** (arquera, espantapájaros, jefes): **Higgsfield**, con entrenamiento de personaje (**Soul**) para la coherencia. Sustituye al LoRA del GDD.
- **Escenarios y fondos:** **Midjourney**, con referencias de estilo (`--sref`).
- **Arte de interfaz:** por decidir (probablemente Higgsfield o Midjourney con la capa de la arquera como referencia).
- **Quién genera:** pendiente (ver más abajo).
- **Después de generar:** Claude recorta, separa las piezas para el esqueleto, nombra e integra en Godot siguiendo la **biblia de arte** (`art-bible`).

### Pendiente: usar Higgsfield desde el navegador
Desde esta sesión en la nube, Claude **no puede manejar el navegador del autor**. Opciones:
1. Abrir una sesión en la **app de escritorio de Claude con Claude in Chrome**: Claude maneja la web de Higgsfield (ilimitado) en el navegador del autor.
2. Usar el **conector de Higgsfield** desde aquí, gastando créditos.
3. Claude prepara los prompts exactos y el autor los genera en el navegador y sube las imágenes.
