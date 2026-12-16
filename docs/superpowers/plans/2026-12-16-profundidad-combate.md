# KÓDEX v0.5 — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Armar mazo (8 de 12 Glifos), segundo rival y tres dificultades, sin cambiar la pelea de v0.4 en nivel Fácil.

**Architecture:** `balance.gd` sigue siendo la única fuente de números. `Combat` recibe un `setup {rival, dificultad, mazo}`. Las pantallas nuevas viven en `scripts/prep_screen.gd` y se dibujan con las ayudas de `main.gd`. Lo elegido se guarda con `scripts/ajustes.gd`.

**Tech Stack:** Godot 4.7, GDScript, pruebas como scripts headless (`godot --headless --path . --script tests/<x>.gd`).

**Spec:** `docs/superpowers/specs/2026-12-16-profundidad-combate-design.md`

## Global Constraints

- Todos los números en `balance.gd`, con comentario en español.
- Nivel Fácil + Pantorma + mazo inicial = pelea de v0.4 (mismos resultados de simulación).
- Glifos nuevos en cian/turquesa; dorado solo para el Remate.
- Mazo: 8 cartas, máximo 2 copias por Glifo, Remate máximo 1; el Remate nunca en la primera mano.
- Textos del juego en español.
- Antes de cada prueba con clases nuevas: `godot --headless --path . --import`.

## Review Focus

1. Archivo de ajustes guardado dañado, vacío o con Glifos que ya no existen → se usa el mazo inicial, sin fallar.
2. Mazo con menos de 8 cartas → no se puede pelear ni salir del editor con "LISTO".
3. Drenar contra Escudo → no hace daño y no cura. Canalizar dos veces → se renueva, no se multiplica.
4. Rival "quebrado" que lanza Escudo o Curar → el Glifo se pierde y se avisa en pantalla.
5. Pantallas nuevas en 720×1280 y en pantalla alta 720×1600 → nada se sale ni se pisa.

---

### Task 1: Números y reglas de los Glifos nuevos, rivales y dificultad

**Files:** Modify `balance.gd`, `scripts/combat.gd`. Create `tests/reglas.gd`.

**Interfaces (produce):**
- `Balance.MAZO_INICIAL: Array`, `Balance.MAZO_REGLAS = {"tamano": 8, "copias_max": 2, "unicos": ["remate"]}`, `Balance.GLIFOS_ORDEN: Array` (12 ids).
- `Balance.GLIFOS` + `drenar {costo 4, dano 30, cura_mult 1.0}`, `sobrecarga {costo 3, especial 100}`, `debilitar {costo 3, duracion 6, mult 0.5}`, `quebrar {costo 2, duracion 6}`, `canalizar {costo 1, duracion 6, mult 2.0}`.
- `Balance.RIVALES = {"pantorma": {"estilo", "kodex", "cruzante"}, "rival2": {...}}`, `Balance.RIVALES_ORDEN`.
- `Balance.DIFICULTAD = {"facil"|"normal"|"dificil": {"nombre", "dano", "espera", "aviso"}}`, `Balance.DIFICULTAD_ORDEN`.
- `Combat.new(seed := -1, setup := {})`; campos `rival_id`, `dif_id`, `channel_t`; `Fighter.weak_t`, `weak_mult`, `broken_t`.
- Eventos nuevos: `{"type": "fizzle", "who", "id"}`; golpes con `kind = "drenar"`.

- [ ] Escribir `tests/reglas.gd` (falla): drenar quita 30 y cura 30 (0 contra Escudo); sobrecarga deja `special == 100`; debilitar hace que un `_deal` del rival de 100 quite 50; quebrar pone `shield_t = 0`, `haste_t = 0` y un Escudo/Curar del rival lanzado después emite `fizzle` sin efecto; canalizar duplica la recarga y no se acumula; Fácil+Pantorma con semilla fija da el mismo ganador y tiempo que `Combat.new(seed)` sin setup; dificultad "dificil" multiplica el daño del rival.
- [ ] Implementar en `balance.gd` y `combat.gd`.
- [ ] `tests/reglas.gd` pasa; `tests/sim.gd` da los números de v0.4 (0 % / ~46 % / ~99 %).
- [ ] Commit.

### Task 2: Reglas del mazo y guardado

**Files:** Create `scripts/ajustes.gd`. Extend `tests/reglas.gd`.

**Interfaces (produce):** `class_name Ajustes`
- `static func copias_max(id: String) -> int`
- `static func mazo_valido(m: Array) -> bool`
- `static func puede_anadir(m: Array, id: String) -> bool`
- `static func limpiar(d: Variant) -> Dictionary` → siempre `{"mazo": Array[8 válidos], "rival": id válido, "dificultad": id válido}`
- `static func cargar(ruta := "user://kodex_ajustes.json") -> Dictionary`, `static func guardar(d: Dictionary, ruta := ...) -> void`

- [ ] Pruebas (fallan): mazo inicial válido; 3 Rayos no; 2 Remates no; 7 cartas no; `limpiar(null)`, `limpiar("x")`, `limpiar({"mazo": ["rayo", "inventado"]})` devuelven los valores por defecto; guardar y cargar devuelve lo mismo; archivo con texto basura → valores por defecto.
- [ ] Implementar, pasar, commit.

### Task 3: Arte de los Glifos nuevos y del rival provisional

**Files:** Modify `scripts/glyph_art.gd`, `scripts/kodex_view.gd`.

- `GlyphArt.COLOR` y `RUNAS` para los 5 nuevos (tonos cian/turquesa); `efecto(id)` para los 5; `static func descripcion(id) -> String` (frase completa con los números de balance, para los 12).
- `KodexView.setup(k)` admite cualquier `kind`, reinicia `tex`; colores por tipo (`rival2` = `ff6b4a`); figura provisional `_rival2`; campos `weak`, `broken` con su efecto visual.
- [ ] Verificar con captura (Task 5). Commit junto con Task 4.

### Task 4: Pantallas y flujo

**Files:** Create `scripts/prep_screen.gd`. Modify `scripts/main.gd`.

**Interfaces:**
- `class_name PrepScreen`: `rival`, `dificultad`, `mazo: Array[String]`, `modo` ("prep" | "mazo"), `fight_rect`, `deck_rect`, `done_rect`, `rival_rects`, `dif_rects`, `slot_rects`, `cell_rects`; `func layout(V, top_pad, bottom_pad)`, `func draw(ci)`, `func tap(p) -> String` (devuelve `"pelear"` al tocar ¡PELEAR! con mazo válido), `func setup() -> Dictionary`.
- `main.gd`: `Phase { TITLE, PREP, INTRO, FIGHT, KO, END }`; `prep: PrepScreen`; `change_rect` (botón CAMBIAR); `_new_fight()` usa `prep.setup()` y cambia la vista y el color del rival; textos con el nombre real del rival; estados, pistas y efectos de los Glifos nuevos; evento `fizzle`.

- [ ] Implementar. `tests/shots.gd` recorre: portada → preparar → editor de mazo → pelea → final → OTRA VEZ y CAMBIAR; acepta `[carpeta ancho alto bot rival dificultad]`.
- [ ] Capturas en 720×1280 y 720×1600 revisadas a ojo. Commit.

### Task 5: Bot, simulación y ajuste de balance

**Files:** Modify `tests/bot.gd`, `tests/sim.gd`, `balance.gd`.

- Bot "listo" usa los 5 Glifos nuevos. `sim.gd` mide rival × nivel × estilo con el mazo inicial, y tres mazos de ejemplo (ataque, defensa, control) con el bot listo.
- [ ] Ajustar `DIFICULTAD` y `rival2` hasta: listo ≈ 95 / 70 / 40 % (Fácil / Normal / Difícil), "nada" ≈ 0 %, peleas de 60–120 s, ningún mazo de ejemplo > 90 % en Difícil contra los dos rivales.
- [ ] Commit con la tabla medida.

### Task 6: Versión, README, APK

- [ ] `project.godot` 0.5.0, `export_presets.cfg` código 5 / "0.5.0", pie de la portada, README (cómo se juega, tabla de 12 Glifos, rivales, dificultades, balance medido), capturas nuevas en `docs/capturas/`.
- [ ] Exportar APK, verificar firma, commit y push.
