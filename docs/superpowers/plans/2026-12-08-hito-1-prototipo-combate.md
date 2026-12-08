# Hito 1 — Prototipo gris de combate: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Prototipo jugable (web y Godot) de toque + combo + automático, fases sin fin con jefe de campana cada 10, loot de arco, mejoras con oro, Siega con Yggdrasil mínimo y guardado local.

**Architecture:** Lógica pura en `src/core/` que avanza en pasos fijos de 0,1 s y devuelve eventos (`Array[Dictionary]`); `src/services/` guarda el estado; `src/game/` solo dibuja y reenvía toques. Todos los números ajustables salen de `balance/*.csv` → `data/*.json`.

**Tech Stack:** Godot 4.7.2, GDScript tipado, GUT 9.7.1, `BigNum` (hito 0), `tools/csv_to_json.py`, `tools/check_coverage.py`.

**Spec:** `docs/superpowers/specs/2026-12-08-hito-1-prototipo-combate-design.md`

## Global Constraints
- `src/core/` sin nodos ni `Engine`/`Time`: el tiempo solo entra por `tick()` (0,1 s).
- Vida, daño, oro y costes son `BigNum`; niveles, fases y Semillas son `int`.
- Ningún número de equilibrio en el código: todo viene de `Balance` (datos de `data/*.json`).
- Azar solo vía el `RandomNumberGenerator` que recibe `Battle`, con semilla guardada en `GameState.rng_seed`.
- gdlint limpio, cobertura ≥ 80 % en `src/core/` y `src/services/`, todos los tests en verde.
- `data/*.json` solo con `python tools/csv_to_json.py` (un hook bloquea editarlos).
- Textos de interfaz en español (la traducción ES/EN es del hito 5).

## Review Focus
1. **Pestaña en segundo plano en la web** (llega un `delta` de 30 s): el juego no se congela; se simulan como mucho 50 pasos por fotograma → test en Task 3.
2. **Guardado corrupto o de versión desconocida:** partida nueva y el archivo se renombra a `save.bad.json`, nunca se borra → test en Task 7.
3. **Tocar entre enemigos, tras morir o con el jefe muerto:** se ignora sin error → test en Task 5.
4. **Espíritu activado sin aviso:** entra en recarga y la campana siguiente, si cae dentro, no se puede bloquear → test en Task 6.
5. **Comprar sin oro, talento al máximo o Siega antes de la fase 11:** devuelve `false` y el estado no cambia → tests en Task 4.

---

### Task 1: Datos de equilibrio y `Balance`

**Files:**
- Create: `balance/params.csv` (`key,value`), `balance/upgrades.csv` (`id,per_level,base_cost,cost_growth`), `balance/talents.csv` (`id,per_level,max_level`); generar `data/*.json`.
- Create: `src/core/balance.gd`
- Test: `tests/unit/test_balance.gd`

**Interfaces:**
- Produces `class_name Balance extends RefCounted`:
  - `static func load_default() -> Balance` (lee `res://data/params.json`, `upgrades.json`, `talents.json`)
  - `func _init(params: Array, upgrades: Array, talents: Array)` (filas tal como salen del JSON)
  - `func param(key: String) -> float`
  - `func enemies_in_phase(phase: int) -> int` → `5 + phase / 2`, tope `10`
  - `func enemy_hp(phase: int) -> BigNum`, `enemy_damage(phase)`, `enemy_gold(phase)`, `boss_hp(phase)`, `boss_gold(phase)`
  - `func is_boss_phase(phase: int) -> bool` → `phase % 10 == 0`
  - `func zone_start(phase: int) -> int` → `10 * ((phase - 1) / 10) + 1`
  - `func upgrade_ids() -> Array[String]`, `upgrade_bonus(id, level) -> float`, `upgrade_cost(id, level) -> BigNum`
  - `func talent_ids() -> Array[String]`, `talent_max_level(id) -> int`, `talent_cost(level) -> int` (= `level + 1`), `talent_bonus(id, level) -> float` (= `0.1 * level`)
  - `func seeds_for(max_phase: int) -> int` → `max_phase * max_phase / 10`
- Claves de `params.csv` (valores de la tabla del spec): `tick_s=0.1, spawn_gap_s=0.5, enemy_hp_base=10, enemy_hp_growth=1.55, enemy_dmg_base=2, enemy_dmg_growth=1.4, enemy_attack_interval_s=2, enemy_gold_base=2, enemy_gold_growth=1.5, tap_damage_base=1, auto_damage_base=2, auto_interval_s=1, archer_hp_base=50, regen_pct_per_s=1, combo_taps=20, combo_decay_delay_s=1, combo_decay_per_s=4, combo_multiplier=10, boss_hp_mult=12, boss_gold_mult=10, bell_interval_s=8, bell_warning_s=1.5, bell_hit_pct=40, shield_cooldown_s=5, fury_start_s=30, fury_step_s=5, fury_damage_mult=1.5, fury_interval_mult=0.85, loot_chance=0.08, loot_min_pct=5, loot_max_pct=15, loot_phase_growth=0.2, death_phases_back=2`.
- Filas de `upgrades.csv`: `tap,1,5,1.15` · `auto,2,5,1.15` · `hp,10,5,1.15`. Filas de `talents.csv`: `tap,0.1,5` · `auto,0.1,5` · `gold,0.1,5`.

- [ ] **Step 1:** Escribe `test_balance.gd` con: `enemy_hp(1)` = 10; `enemy_hp(3)` ≈ 24.025; `enemies_in_phase(1)` = 5, `(10)` = 10, `(40)` = 10; `boss_hp(10)` = 12 × `enemy_hp(10)`; `is_boss_phase(10)` y no `(11)`; `zone_start(10)` = 1, `(11)` = 11, `(20)` = 11; `upgrade_cost("tap", 0)` = 5, `(…, 2)` ≈ 6.6125; `seeds_for(11)` = 12; `talent_cost(0)` = 1; `param("nope")` → `push_error` y 0.
- [ ] **Step 2:** Ejecuta GUT: falla (no existe `Balance`).
- [ ] **Step 3:** Crea los CSV, ejecuta `python tools/csv_to_json.py` e implementa `Balance` (índice por `key`/`id` en diccionarios).
- [ ] **Step 4:** GUT en verde y `python tools/csv_to_json.py --check` → `OK`.
- [ ] **Step 5:** Commit `Add balance data and Balance formulas`.

### Task 2: `GameState` y estadísticas de la arquera

**Files:**
- Create: `src/core/game_state.gd`, `src/core/archer_stats.gd`
- Test: `tests/unit/test_game_state.gd`, `tests/unit/test_archer_stats.gd`

**Interfaces:**
- Consumes: `Balance` (Task 1).
- Produces `class_name GameState extends RefCounted` con `var phase := 1`, `var max_phase_cycle := 1`, `var best_phase := 1`, `var gold := BigNum.new()`, `var upgrades := {}` (id → int), `var bow_pct := 0.0`, `var seeds := 0`, `var talents := {}` (id → int), `var harvests := 0`, `var rng_seed := 0`; `func to_dict() -> Dictionary` (BigNum como `str()`), `static func from_dict(d: Dictionary) -> GameState` (claves que faltan → valor por defecto), `func level(id: String) -> int` y `func talent(id: String) -> int` (0 si falta).
- Produces `class_name ArcherStats` con funciones estáticas `(state: GameState, balance: Balance)`: `tap_damage() -> BigNum` = `(tap_damage_base + bonus("tap")) × (1 + bow_pct/100) × (1 + talent_bonus("tap"))`; `auto_damage() -> BigNum` igual con `auto`; `max_hp() -> BigNum` = `archer_hp_base + bonus("hp")`; `gold_mult() -> float` = `1 + talent_bonus("gold")`.

- [ ] **Step 1:** Tests: ida y vuelta de `to_dict`/`from_dict` con `gold = BigNum.new(1.5, 400)` y diccionarios de niveles; `from_dict({})` da los valores por defecto; `tap_damage` con nivel `tap` 2, `bow_pct` 50 y talento `tap` 1 = (1+2)×1.5×1.1 = 4.95; `max_hp` con `hp` 3 = 80; `gold_mult` con talento `gold` 2 = 1.2.
- [ ] **Step 2:** GUT: fallan.
- [ ] **Step 3:** Implementa ambas clases.
- [ ] **Step 4:** GUT en verde.
- [ ] **Step 5:** Commit `Add GameState and ArcherStats`.

### Task 3: Paso fijo

**Files:**
- Create: `src/core/fixed_step.gd` · Test: `tests/unit/test_fixed_step.gd`

**Interfaces:**
- Produces `class_name FixedStep extends RefCounted`: `func _init(step_s: float, max_steps: int = 50)`; `func advance(delta: float) -> int` (pasos a simular; el sobrante se acumula; si supera `max_steps`, devuelve `max_steps` y descarta el resto).

- [ ] **Step 1:** Tests: `advance(0.25)` con paso 0.1 → 2 y luego `advance(0.05)` → 1; `advance(30.0)` → 50 y después `advance(0.0)` → 0 (Review Focus 1).
- [ ] **Step 2–4:** rojo → implementa → verde.
- [ ] **Step 5:** Commit `Add FixedStep accumulator`.

### Task 4: Economía (mejoras, talentos, Siega) y loot

**Files:**
- Create: `src/core/economy.gd`, `src/core/loot.gd`
- Test: `tests/unit/test_economy.gd`, `tests/unit/test_loot.gd`

**Interfaces:**
- Consumes: `Balance`, `GameState`.
- Produces `class_name Economy` (estáticas): `buy_upgrade(state, balance, id: String) -> bool` (resta oro, sube nivel); `buy_talent(state, balance, id: String) -> bool` (resta Semillas, tope `talent_max_level`); `can_harvest(state) -> bool` (`max_phase_cycle >= 11`); `harvest_preview(state, balance) -> int`; `harvest(state, balance) -> int` (suma Semillas, `harvests += 1`; pone `phase = 1`, `max_phase_cycle = 1`, `gold = 0`, `upgrades = {}`, `bow_pct = 0`; conserva `seeds`, `talents` y `best_phase`).
- Produces `class_name Loot` (estática): `roll(balance, rng: RandomNumberGenerator, phase: int, is_boss: bool) -> float` (−1 si no cae; si cae, `randf_range(loot_min_pct, loot_max_pct) × (1 + loot_phase_growth × (phase − 1))`; el jefe siempre suelta).

- [ ] **Step 1:** Tests de Economy: compra con oro justo (5) → `true`, oro 0, nivel 1; sin oro → `false` y estado igual (Review Focus 5); talento al nivel 5 → `false`; `can_harvest` falso en la fase 10 del ciclo y verdadero en la 11; `harvest` con `max_phase_cycle` 11 → devuelve 12 y deja todo como dice la interfaz; `harvest` sin poder → 0 y nada cambia.
- [ ] **Step 2:** Tests de Loot con `rng.seed = 1`: en 1000 tiradas de enemigo normal en la fase 1 cae entre el 5 y el 11 %; el jefe siempre suelta; con fase 10, todo valor está en [14, 42].
- [ ] **Step 3–4:** rojo → implementa → verde.
- [ ] **Step 5:** Commit `Add upgrades, talents, harvest and bow loot`.

### Task 5: Combate de fases normales

**Files:**
- Create: `src/core/battle.gd` · Test: `tests/unit/test_battle.gd`

**Interfaces:**
- Consumes: `Balance`, `GameState`, `ArcherStats`, `Loot`.
- Produces `class_name Battle extends RefCounted`:
  - `func _init(state: GameState, balance: Balance, rng: RandomNumberGenerator)` (empieza la fase `state.phase` con vida llena).
  - `func tick() -> Array[Dictionary]` (0,1 s), `func tap() -> Array[Dictionary]`, `func activate_shield() -> Array[Dictionary]`.
  - Lectura: `archer_hp: BigNum`, `enemy_hp: BigNum`, `enemy_max_hp: BigNum`, `enemy_index: int`, `enemies_total: int`, `combo: float` (0–1), `is_boss: bool`, `bell_time_left: float` (−1 sin aviso), `shield_cooldown: float`, `fury_level: int`, `has_enemy() -> bool`.
  - Eventos `{"type": ...}`: `tap_hit {amount}`, `combo_hit {amount}`, `auto_hit {amount}`, `archer_hit {amount}`, `enemy_killed {gold}`, `loot {pct, equipped}`, `phase_cleared {phase}` (ya con `state.phase` nueva), `death {phase}` (ya retrocedida), `bell`, `blocked`, `bell_hit {amount}`, `shield {ok}`, `fury {level}`, `boss_spawned`.
- Reglas: lo del spec, en "Flujo de partida". Al morir el último enemigo de una fase que no es de jefe, sube `phase` y `max_phase_cycle`/`best_phase` (cada uno, máximo de su valor y de `phase`). En una fase de jefe, tras sus enemigos aparece el jefe (`boss_spawned`). El combo se vacía `combo_decay_per_s / combo_taps` por segundo tras `combo_decay_delay_s` sin tocar. La arquera regenera `regen_pct_per_s` % por segundo.

- [ ] **Step 1:** Tests con `rng.seed = 7` y un `Balance` real:
  - `tap()` resta `tap_damage` a `enemy_hp`.
  - 20 toques → un `combo_hit` de 10 × `tap_damage` y `combo` vuelve a 0.
  - Sin tocar, `combo` 0.5 baja tras 1 s, a 4/20 por segundo.
  - 10 ticks → 1 `auto_hit` de 2.
  - 20 ticks → 1 `archer_hit` de 2.
  - Matar los 5 enemigos de la fase 1 → `phase_cleared`, con `state.phase` 2 y oro sumado.
  - Morir en la fase 5 lleva a la fase 3; en la 11, se queda en la 11.
  - `tap()` entre enemigos (durante los 0,5 s) devuelve `[]` y no cambia nada (Review Focus 3).
- [ ] **Step 2–4:** rojo → implementa (máquina de estados `SPAWNING`/`FIGHTING`) → verde.
- [ ] **Step 5:** Commit `Add fixed-step battle for normal phases`.

### Task 6: Jefe (campana, espíritu, furia) y comprobación del ×4

**Files:**
- Modify: `src/core/battle.gd` · Test: `tests/unit/test_battle_boss.gd`, `tests/unit/test_balance_targets.gd`

**Interfaces:**
- Consumes/Produces: los de Task 5 (`bell_time_left`, `shield_cooldown`, `fury_level`, eventos `bell`, `blocked`, `bell_hit`, `shield`, `fury`).

- [ ] **Step 1:** Tests (estado en la fase 10 con los enemigos ya muertos, o un constructor de ayuda en el test):
  - Campana a los 8 s.
  - `activate_shield` dentro del aviso → `blocked` y sin daño.
  - Sin responder → `bell_hit` del 40 % de la vida máxima.
  - Espíritu activado sin aviso → `shield {ok: false}` y recarga de 5 s. Si la campana cae dentro de la recarga, el golpe entra (Review Focus 4).
  - A los 30 s, `fury {level: 1}`: el golpe normal pasa a ×1.5 y el intervalo a ×0.85. El golpe de campana sigue siendo el 40 %.
  - Jefe muerto → `phase_cleared` con `phase` 11 y `can_harvest` verdadero.
  - Morir ante el jefe → fase 8 y la furia empieza de cero.
- [ ] **Step 2:** `test_balance_targets.gd`: en la fase 1, durante 10 s simulados con un toque cada 2 ticks (5 toques/s), el daño total de toques y combo dividido entre el automático está entre 3 y 5.
- [ ] **Step 3–4:** rojo → implementa → verde.
- [ ] **Step 5:** Commit `Add boss bell, protective spirit and fury`.

### Task 7: Guardado local

**Files:**
- Create: `src/services/save_service.gd` · Test: `tests/unit/test_save_service.gd`

**Interfaces:**
- Consumes: `GameState.to_dict/from_dict`.
- Produces `class_name SaveService extends RefCounted`: `const VERSION := 1`; `func _init(path: String = "user://save.json")`; `func save(state: GameState) -> bool` (escribe `{"version": 1, "state": ...}` en `path + ".tmp"` y lo renombra, para no dejar un archivo a medias); `func load_state() -> GameState` (sin archivo → partida nueva con `rng_seed` aleatoria; JSON inválido o `version` desconocida → renombra a `save.bad.json` y partida nueva).

- [ ] **Step 1:** Tests en `user://test_saves/`: ida y vuelta conserva la fase, el oro 1.5e400 y los talentos; sin archivo da fase 1; basura (`"{no json"`) da partida nueva y existe `save.bad.json` (Review Focus 2); `version` 99 hace lo mismo. `after_each` borra la carpeta.
- [ ] **Step 2–4:** rojo → implementa → verde.
- [ ] **Step 5:** Commit `Add versioned local save`.

### Task 8: Pantalla gris jugable

**Files:**
- Create: `assets/placeholder/archer.png`, `assets/placeholder/scarecrow.png` (recortes del concepto maestro; `art/` tiene `.gdignore` y Godot no la ve), `src/game/battle_view.gd`, `src/game/ui/upgrades_tab.gd`, `src/game/ui/talents_tab.gd`, `src/game/ui/equipment_tab.gd`
- Modify: `src/game/main.tscn`, `src/game/main.gd`

**Interfaces:**
- Consumes: todo lo anterior. `main.gd` crea `Balance.load_default()`, `SaveService`, el `GameState` cargado, un `RandomNumberGenerator` con `state.rng_seed` y `Battle`; en `_process(delta)` llama a `tick()` tantas veces como diga `FixedStep.advance(delta)` y pasa los eventos a la vista; un `InputEventScreenTouch`/clic en el ~60 % superior llama a `tap()`.
- Guarda con `SaveService.save` en `phase_cleared`, `death`, tras comprar y tras la Siega.

- [ ] **Step 1:** Recorta los placeholders del concepto (arquera, mitad derecha; espantapájaros, mitad izquierda) en `assets/placeholder/`.
- [ ] **Step 2:** Montaje según el boceto del spec:
  - Cabecera: fase, vuelta y oro.
  - Combate: sprites, barras de vida, números flotantes y temblor en `combo_hit`.
  - Aviso de campana: texto grande "¡CAMPANA!" con la cuenta atrás.
  - Fila de habilidades: barra de combo y botón del espíritu, con su recarga.
  - Pestañas: Mejoras, Equipo (arco y su %), Herrería (desactivada), Yggdrasil (talentos y botón de Siega con las Semillas que daría y confirmación) y Salón (desactivada).
  - Un `Battle` nuevo tras la Siega.
- [ ] **Step 3:** Prueba manual: `$GODOT --path .` → tocar mata enemigos, sube la fase, suena la campana en la fase 10, el espíritu la bloquea, la Siega deja la fase en 1 con 12 Semillas, y cerrar y abrir conserva la partida. También `--headless --quit-after 300` sin errores.
- [ ] **Step 4:** Commit `Add grey playable battle screen`.

### Task 9: Cierre

- [ ] **Step 1:** `gdformat --check src tests`, `gdlint src tests`, GUT, `python tools/check_coverage.py` (≥ 80 %) y `python -m unittest discover -s tools/tests`, todo en verde.
- [ ] **Step 2:** Actualiza el GDD: pasa las fórmulas de "Pendientes" a una tabla que remita a `balance/*.csv`; el GDD §11 marca el hito 1 en curso y `CLAUDE.md` pasa al hito 2.
- [ ] **Step 3:** Revisión con `code-review`, corrige y crea el milestone "Hito 1" con sus issues y la PR (base `feat/hito-0-base`), con la descripción en español y cómo probarlo.
