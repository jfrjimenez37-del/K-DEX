extends Node2D
## Pantalla de la pelea: dibuja la arena, las barras, los Glifos y todos los
## efectos ("juice"). Las reglas están en combat.gd y los números en balance.gd.

enum Phase { TITLE, PREP, INTRO, FIGHT, KO, END }

const F_BIG: FontFile = preload("res://assets/fonts/Bangers-Regular.ttf")
const F_UI: FontFile = preload("res://assets/fonts/Rajdhani-Bold.ttf")

const C_VOLT := Color("ffc93c")
const C_PANT := Color("8a8fff")
const C_ENERGY := Color("38b6ff")        # azul del guantelete de Kai
const C_STEEL := Color("24364f")         # armazón del guantelete
const C_STEEL_EDGE := Color("5f88ba")
const C_GLYPH := GlyphArt.TURQUESA       # energía de los Glifos
const C_PANEL := Color("080b1c")
const C_INK := Color("05040c")

var combat: Combat
var prep: PrepScreen                     # pantallas de antes de la pelea
var side_col: Array[Color] = [C_VOLT, C_PANT]
var phase: int = Phase.TITLE
var phase_t := 0.0
var ui_t := 0.0

# Medidas de la pantalla (se recalculan si cambia el tamaño)
var V := Vector2(720, 1280)
var top_pad := 16.0
var bottom_pad := 20.0
var top_h := 216.0
var arena_rect := Rect2()
var card_rects: Array[Rect2] = [Rect2(), Rect2(), Rect2()]
var again_rect := Rect2()
var change_rect := Rect2()
var y_cards := 0.0
var y_energy := 0.0
var y_psp := 0.0
var y_php := 0.0
var y_pname := 0.0

# Nodos
var world: Node2D
var bg_node: Node2D
var fx_node: Node2D
var hud_node: Node2D
var over_node: Node2D
var views: Array[KodexView] = []
var _sb := StyleBoxFlat.new()

# Sensación de golpe
var trauma := 0.0
var hitstop := 0.0
var flash_col := Color.WHITE
var flash_a := 0.0
var kick: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var prev_pos: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var disp_hp: Array[float] = [1.0, 1.0]
var ghost_hp: Array[float] = [1.0, 1.0]
var hp_shake: Array[float] = [0.0, 0.0]
var card_anim: Array[float] = [1.0, 1.0, 1.0]
var card_deny: Array[float] = [0.0, 0.0, 0.0]
var card_ready: Array[bool] = [false, false, false]
var energy_pop := 0.0
var cast_origin: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var furia_t := -1.0
var result_won := false

# Efectos
var parts: Array[Dictionary] = []
var texts: Array[Dictionary] = []
var bolts: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var slashes: Array[Dictionary] = []
var blooms: Array[Dictionary] = []
var motes: Array[Dictionary] = []


func _ready() -> void:
	randomize()
	world = Node2D.new()
	add_child(world)
	bg_node = _mk(world, _draw_bg)
	for i in 2:
		var v := KodexView.new()
		v.setup("voltrion" if i == 0 else "pantorma")
		world.add_child(v)
		views.append(v)
	fx_node = _mk(world, _draw_fx)
	fx_node.z_index = 200
	hud_node = _mk(self, _draw_hud)
	hud_node.z_index = 300
	over_node = _mk(self, _draw_over)
	over_node.z_index = 400
	for i in 26:
		motes.append({"p": Vector2(randf(), randf()), "s": randf_range(0.02, 0.07), "r": randf_range(1.5, 4.0),
				"ph": randf() * TAU})
	prep = PrepScreen.new(self)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_new_fight()
	_sync_views(0.0, 0.0)


func _mk(parent: Node, fn: Callable) -> Node2D:
	var n := Node2D.new()
	parent.add_child(n)
	n.draw.connect(fn.bind(n))
	return n


func _layout() -> void:
	V = get_viewport_rect().size
	top_pad = 16.0
	bottom_pad = 20.0
	if OS.has_feature("mobile"):
		var ws := Vector2(DisplayServer.window_get_size())
		var sa := DisplayServer.get_display_safe_area()
		if ws.y > 0.0 and sa.size.y > 0:
			top_pad = maxf(16.0, float(sa.position.y) * V.y / ws.y + 8.0)
			bottom_pad = maxf(20.0, (ws.y - float(sa.end.y)) * V.y / ws.y + 12.0)
	top_h = top_pad + 204.0
	var cw := (V.x - 56.0 - 28.0) / 3.0
	y_cards = V.y - bottom_pad - 236.0
	y_energy = y_cards - 100.0      # deja sitio para las pistas encima de las cartas
	y_psp = y_energy - 34.0
	y_php = y_psp - 44.0
	y_pname = y_php - 12.0
	for i in 3:
		card_rects[i] = Rect2(28.0 + i * (cw + 14.0), y_cards, cw, 236.0)
	var a_top := top_h + 150.0
	var a_bot := y_pname - 64.0
	arena_rect = Rect2(46.0, a_top, V.x - 92.0, maxf(260.0, a_bot - a_top))
	again_rect = Rect2(V.x * 0.5 - 220.0, V.y * 0.5 + 236.0, 440.0, 116.0)
	change_rect = Rect2(V.x * 0.5 - 180.0, V.y * 0.5 + 376.0, 360.0, 78.0)
	prep.layout(V, top_pad, bottom_pad)


func _new_fight() -> void:
	combat = Combat.new(-1, prep.setup())
	if views[1].kind != combat.rival_id:
		views[1].setup(combat.rival_id)
	side_col[1] = KodexView.color_de(combat.rival_id)
	parts.clear(); texts.clear(); bolts.clear(); rings.clear(); slashes.clear(); blooms.clear()
	trauma = 0.0
	hitstop = 0.0
	flash_a = 0.0
	furia_t = -1.0
	for i in 2:
		disp_hp[i] = 1.0
		ghost_hp[i] = 1.0
		kick[i] = Vector2.ZERO
		prev_pos[i] = combat.f[i].pos
		views[i].ko_t = -1.0
		views[i].flash = 0.0
		views[i].modulate = Color.WHITE
	for i in 3:
		card_anim[i] = 0.0
		card_ready[i] = false


func _set_phase(p: int) -> void:
	phase = p
	phase_t = 0.0
	match p:
		Phase.INTRO:
			Sfx.play("start")
			Sfx.music(true, 1.0)
		Phase.END:
			Sfx.music(false)
			Sfx.play("win" if result_won else "lose")


# ---------------------------------------------------------------- bucle ----

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	phase_t += delta
	ui_t += delta
	prep.update(delta)
	var sim_dt := 0.0
	match phase:
		Phase.INTRO:
			if phase_t >= 1.25:
				_set_phase(Phase.FIGHT)
		Phase.FIGHT:
			if hitstop > 0.0:
				hitstop -= delta
			else:
				sim_dt = delta
		Phase.KO:
			hitstop = maxf(0.0, hitstop - delta)
			if phase_t >= 1.9:
				_set_phase(Phase.END)
	if sim_dt > 0.0:
		combat.step(sim_dt)
		_drain_events()
	var slow := 1.0
	if hitstop > 0.0:
		slow = 0.15
	elif phase == Phase.KO:
		slow = 0.35
	_sync_views(delta, sim_dt)
	_update_fx(delta * slow, delta)
	_update_ui(delta)
	bg_node.queue_redraw()
	fx_node.queue_redraw()
	hud_node.queue_redraw()
	over_node.queue_redraw()


func _drain_events() -> void:
	for e in combat.events:
		_on_event(e)
	combat.events.clear()


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and event.pressed):
		return
	tap(event.position)


## Un toque en la pantalla (también lo usan las pruebas automáticas).
func tap(p: Vector2) -> void:
	match phase:
		Phase.TITLE:
			if phase_t > 0.3:
				Sfx.play("ready")
				_set_phase(Phase.PREP)
		Phase.PREP:
			if phase_t > 0.25 and prep.tap(p) == "pelear":
				_new_fight()
				_sync_views(0.0, 0.0)
				_set_phase(Phase.INTRO)
		Phase.FIGHT:
			for i in 3:
				if card_rects[i].grow(6.0).has_point(p):
					_try_card(i)
					return
		Phase.END:
			if phase_t > 0.7 and again_rect.grow(10.0).has_point(p):
				Sfx.play("ready")
				_new_fight()
				_set_phase(Phase.INTRO)
			elif phase_t > 0.7 and change_rect.grow(10.0).has_point(p):
				Sfx.play("tick")
				_set_phase(Phase.PREP)


## Sonido para las pantallas de antes de la pelea (prep_screen.gd).
func snd(sound: String, pitch := 1.0, vol := 0.0) -> void:
	Sfx.play(sound, pitch, vol)


func _try_card(i: int) -> void:
	if combat.play_card(i):
		_drain_events()
	else:
		card_deny[i] = 1.0
		Sfx.play("deny")


# ----------------------------------------------------------- coordenadas ----

func _w(p: Vector2) -> Vector2:
	return arena_rect.position + Vector2(p.x / Combat.ARENA.x * arena_rect.size.x,
			p.y / Combat.ARENA.y * arena_rect.size.y)


func _depth(p: Vector2) -> float:
	return lerpf(0.74, 0.96, clampf(p.y / Combat.ARENA.y, 0.0, 1.0))


func _body(i: int) -> Vector2:
	return views[i].position + Vector2(0, -95.0) * views[i].scale.y


func _sync_views(delta: float, sim_dt: float) -> void:
	for i in 2:
		var x: Combat.Fighter = combat.f[i]
		var o: Combat.Fighter = combat.f[1 - i]
		var v := views[i]
		kick[i] = kick[i].lerp(Vector2.ZERO, minf(1.0, delta * 12.0))
		v.position = _w(x.pos) + kick[i]
		v.scale = Vector2.ONE * _depth(x.pos)
		v.z_index = 10 + int(x.pos.y / 6.0)
		v.st = x.state
		v.st_t = x.t
		v.shield = x.shield_t
		v.counter = x.counter_t
		v.haste = x.haste_t
		v.stun = x.stun_t
		v.weak = x.weak_t
		v.broken = x.broken_t
		v.special_full = x.special >= 100.0
		v.charge = clampf(x.t / float(x.cfg["especial_carga"]), 0.0, 1.0) if x.state == Combat.St.SP_CHARGE else 0.0
		var d := (o.pos - x.pos)
		if d.length() > 1.0:
			v.dir = d.normalized()
		if sim_dt > 0.0:
			v.vel = (x.pos - prev_pos[i]) / sim_dt
			prev_pos[i] = x.pos
		if x.state == Combat.St.KO and v.ko_t >= 0.0:
			v.ko_t += delta


func _update_ui(delta: float) -> void:
	trauma = maxf(0.0, trauma - delta * 1.9)
	var sh := trauma * trauma * 26.0
	world.position = Vector2(randf_range(-sh, sh), randf_range(-sh, sh))
	hud_node.position = world.position * 0.25
	flash_a = maxf(0.0, flash_a - delta * 3.2)
	energy_pop = maxf(0.0, energy_pop - delta * 4.0)
	if furia_t >= 0.0:
		furia_t += delta
	for i in 2:
		var fr := combat.f[i].frac()
		disp_hp[i] = lerpf(disp_hp[i], fr, minf(1.0, delta * 18.0))
		if ghost_hp[i] > fr:
			ghost_hp[i] = maxf(fr, ghost_hp[i] - delta * 0.22)
		else:
			ghost_hp[i] = fr
		hp_shake[i] = maxf(0.0, hp_shake[i] - delta * 5.0)
	for i in 3:
		card_anim[i] = minf(1.0, card_anim[i] + delta * 4.5)
		card_deny[i] = maxf(0.0, card_deny[i] - delta * 4.0)
		var ok := phase == Phase.FIGHT and combat.can_play(i)
		if ok and not card_ready[i] and card_anim[i] >= 1.0:
			Sfx.play("tick", 1.0 + 0.12 * i, -6.0)
		card_ready[i] = ok


# ---------------------------------------------------------------- eventos ----

func _on_event(e: Dictionary) -> void:
	match String(e["type"]):
		"hit":
			_on_hit(e)
		"dodge":
			var w: int = e["who"]
			_ftext(_body(w) + Vector2(0, -90), "¡ESQUIVA!", Color("9be7ff"), 40)
			_ring(_body(w), Color("9be7ff"), 30, 110, 0.3, 4)
			Sfx.play("dodge", randf_range(0.95, 1.1))
		"whiff":
			Sfx.play("whiff")
		"blocked":
			var w2: int = e["who"]
			var sc := GlyphArt.color("escudo")
			_ftext(_body(w2) + Vector2(0, -100), "¡BLOQUEADO!", sc, 44)
			_ring(_body(w2), sc, 90, 170, 0.3, 7)
			_burst(_body(w2), sc, 14, 420, 0.4, 5)
			_shake(0.2)
			Sfx.play("block", randf_range(0.95, 1.05))
		"counter":
			var w3: int = e["who"]
			var cc := GlyphArt.color("contraataque")
			_ftext(_body(w3) + Vector2(0, -120), "¡CONTRAATAQUE!", cc, 50)
			_ring(_body(w3), cc, 60, 220, 0.4, 9)
			_flash(cc, 0.25)
			Sfx.play("contra")
		"glyph":
			_on_glyph(e)
		"telegraph":
			Sfx.play("warn")
		"fizzle":
			var wf: int = e["who"]
			var qc := GlyphArt.color("quebrar")
			_ftext(_body(wf) + Vector2(0, -130), "¡" + GlyphArt.nombre(String(e["id"])).to_upper() + " ROTO!", qc, 46, 1.2)
			_ring(_body(wf), qc, 150, 40, 0.35, 7)
			_burst(_body(wf), qc, 18, 460, 0.45, 5)
			Sfx.play("cut", 1.2)
		"sp_charge":
			var w4: int = e["who"]
			Sfx.play("charge", 1.0 if w4 == 0 else 0.85)
			_ftext(_body(w4) + Vector2(0, -150), "¡" + String(combat.f[w4].cfg["especial_nombre"]).to_upper() + "!",
					side_col[w4], 40, 1.3)
		"sp_dash":
			Sfx.play("dodge", 0.7, 2.0)
		"stun":
			var w5: int = e["who"]
			var uc := GlyphArt.color("aturdir")
			_ftext(_body(w5) + Vector2(0, -130), "¡ATURDIDO!", uc, 44)
			_ring(_body(w5), uc, 40, 190, 0.45, 8)
			Sfx.play("stun")
		"interrupt":
			var w6: int = e["who"]
			_ftext(_body(w6) + Vector2(0, -180), "¡ESPECIAL CORTADO!", Color.WHITE, 46, 1.4)
			_shake(0.4)
			Sfx.play("cut")
		"heal":
			var w7: int = e["who"]
			var hc := GlyphArt.color("curar")
			if float(e["amt"]) >= 1.0:
				_ftext(_body(w7) + Vector2(0, -110), "+%d" % int(round(float(e["amt"]))), hc, 56)
			_ring(_body(w7), hc, 30, 170, 0.5, 6)
			for k in 22:
				parts.append({"p": _body(w7) + Vector2(randf_range(-70, 70), randf_range(-20, 90)),
						"v": Vector2(randf_range(-20, 20), randf_range(-260, -120)), "life": 0.0,
						"max": randf_range(0.5, 0.9), "col": hc, "size": randf_range(4, 9), "grav": 0.0, "plus": true})
		"furia":
			furia_t = 0.0
			_flash(Color("ff2a2a"), 0.35)
			_shake(0.5)
			Sfx.play("furia")
			Sfx.music_pitch(1.12)
		"ko":
			var w8: int = e["who"]
			result_won = combat.winner == 0
			views[w8].ko_t = 0.0
			hitstop = 0.35
			_shake(1.0)
			_flash(Color.WHITE, 0.8)
			_burst(_body(w8), side_col[1 - w8], 60, 900, 0.9, 8)
			_ring(_body(w8), Color.WHITE, 40, 520, 0.7, 14)
			Sfx.play("ko")
			_vibrate(160)
			_set_phase(Phase.KO)
		"timeout":
			result_won = combat.winner == 0
			_flash(Color.WHITE, 0.6)
			Sfx.play("ko")
			_set_phase(Phase.KO)


func _on_hit(e: Dictionary) -> void:
	var src: int = e["src"]
	var dst: int = e["dst"]
	var dmg: float = e["dmg"]
	var kind: String = e["kind"]
	var big: bool = e["big"]
	var pos := _body(dst) + Vector2(randf_range(-22, 22), randf_range(-26, 26))
	var away := (views[dst].position - views[src].position).normalized()
	if away == Vector2.ZERO:
		away = Vector2.DOWN if dst == 0 else Vector2.UP
	views[dst].flash = 1.0
	hp_shake[dst] = 1.0
	var num_col := Color("ff7b7b") if dst == 0 else Color.WHITE
	var num := str(int(round(dmg)))
	match kind:
		"basic":
			var col: Color = side_col[src]
			_slash(pos, randf_range(-0.9, 0.9) + (0.0 if src == 0 else PI), 170.0 if not big else 250.0, col, 0.16)
			_burst(pos, col, 10 if not big else 22, 520, 0.35, 6, away)
			kick[dst] += away * (16.0 if not big else 34.0)
			if big:
				_ftext(pos + Vector2(0, -34), num, Color("fff06a"), 64, 1.0, away)
				_ftext(pos + Vector2(0, -92), "¡CRÍTICO!", Color("fff06a"), 34)
				_shake(0.5)
				_stop(0.09)
				Sfx.play("crit")
				_vibrate(25)
			else:
				_ftext(pos + Vector2(0, -34), num, num_col, 42, 1.0, away)
				_shake(0.24)
				_stop(0.035)
				Sfx.play("hit", randf_range(0.88, 1.12))
		"special":
			var col2: Color = side_col[src]
			for k in 3:
				_slash(pos, randf_range(0, TAU), 320.0, col2 if k < 2 else Color.WHITE, 0.25)
			_ring(pos, col2, 30, 300, 0.4, 12)
			_ring(pos, Color.WHITE, 10, 200, 0.3, 6)
			_burst(pos, col2, 42, 820, 0.6, 8)
			kick[dst] += away * 60.0
			_ftext(pos + Vector2(0, -50), num, Color("fff06a") if dst == 1 else Color("ff5a5a"), 84, 1.2, away)
			_shake(0.9)
			_stop(0.16)
			_flash(col2, 0.35)
			Sfx.play("special")
			_vibrate(60)
		"rayo", "drenar":
			var rc := GlyphArt.color(kind)
			if kind == "drenar":
				# La vida vuelve hacia quien lo lanzó
				for k in 2:
					_bolt(pos, _body(src) + Vector2(randf_range(-20, 20), 0), GlyphArt.color("curar"))
			for k in 3:
				_bolt(cast_origin[src], pos + Vector2(randf_range(-14, 14), 0), rc if k > 0 else Color.WHITE)
			_bolt(pos + Vector2(randf_range(-60, 60), -600), pos, Color.WHITE)
			_burst(pos, rc, 22, 640, 0.45, 6)
			_ring(pos, rc, 20, 190, 0.3, 8)
			kick[dst] += away * 28.0
			_ftext(pos + Vector2(0, -44), num, rc if dst == 1 else Color("ff7b7b"), 62, 1.0, away)
			_shake(0.5)
			_stop(0.07)
			_vibrate(30)
		"remate":
			var mc := GlyphArt.color("remate")
			_slash(pos, PI * 0.25, 560.0, Color.WHITE, 0.34, 26.0)
			_slash(pos, PI * 0.75, 560.0, mc, 0.34, 26.0)
			_ring(pos, mc, 30, 420, 0.5, 16)
			_ring(pos, Color.WHITE, 10, 300, 0.35, 8)
			_burst(pos, mc, 40, 950, 0.7, 9)
			_burst(pos, Color.WHITE, 26, 700, 0.6, 6)
			kick[dst] += away * 80.0
			_ftext(pos + Vector2(0, -60), num, Color("fff06a") if dst == 1 else Color("ff5a5a"), 108, 1.4, away)
			if big:
				_ftext(pos + Vector2(110, -150), "x2", Color.WHITE, 72, 1.3)
			_shake(1.0)
			_stop(0.22)
			_flash(Color.WHITE, 0.6)
			_vibrate(90)
		"counter":
			var cc := GlyphArt.color("contraataque")
			_slash(pos, randf_range(0, TAU), 300.0, cc, 0.22, 16.0)
			_burst(pos, cc, 26, 700, 0.5, 7, away)
			_ring(pos, cc, 20, 220, 0.3, 8)
			kick[dst] += away * 40.0
			_ftext(pos + Vector2(0, -44), num, cc if dst == 1 else Color("ff7b7b"), 62, 1.0, away)
			_shake(0.55)
			_stop(0.09)
			Sfx.play("crit", 1.15)
			_vibrate(30)


func _on_glyph(e: Dictionary) -> void:
	var side: int = e["side"]
	var id: String = e["id"]
	var col := GlyphArt.color(id)
	var origin: Vector2
	if side == 0:
		var slot: int = e["slot"]
		origin = card_rects[slot].position + Vector2(card_rects[slot].size.x * 0.5, 70.0)
		card_anim[slot] = 0.0
		energy_pop = 1.0
	else:
		origin = Vector2(V.x * 0.5, top_h - 30.0)
	cast_origin[side] = origin
	var target := side
	if id in ["rayo", "aturdir", "remate", "drenar", "debilitar", "quebrar"]:
		target = 1 - side
	# Brillo: el símbolo florece donde se lanza y sobre quien lo recibe.
	_bloom(origin, id, col, 60.0, 190.0, 0.45)
	_bloom(_body(target), id, col, 50.0, 230.0, 0.6)
	_ring(_body(target), col, 30, 210, 0.4, 6)
	_burst(origin, col, 16, 420, 0.5, 5, Vector2.UP if side == 0 else Vector2.DOWN)
	bolts.append({"pts": PackedVector2Array([origin, _body(target)]), "life": 0.0, "max": 0.25, "col": Color(col, 0.8), "w": 10.0})
	_flash(col, 0.30 if side == 0 else 0.18)
	Sfx.play("cast", 1.0 if side == 0 else 0.8, -4.0)
	match id:
		"rayo":
			Sfx.play("rayo")
		"escudo":
			Sfx.play("escudo")
		"curar":
			Sfx.play("curar")
		"acelerar":
			Sfx.play("acelerar")
			_burst(_body(target), col, 24, 500, 0.5, 6)
		"aturdir":
			Sfx.play("aturdir")
		"contraataque":
			Sfx.play("contra", 1.25, -5.0)
		"remate":
			Sfx.play("remate")
		"drenar":
			Sfx.play("rayo", 0.8)
			Sfx.play("curar", 1.1, -4.0)
		"sobrecarga":
			Sfx.play("charge", 1.3)
			_burst(_body(target), col, 30, 620, 0.5, 6, Vector2.UP)
			_ring(_body(target), Color.WHITE, 20, 180, 0.3, 6)
		"debilitar":
			Sfx.play("aturdir", 0.75)
			_ftext(_body(target) + Vector2(0, -130), "¡DEBILITADO!", col, 44)
		"quebrar":
			Sfx.play("cut", 0.9)
			_ftext(_body(target) + Vector2(0, -130), "¡QUEBRADO!", col, 44)
			_burst(_body(target), col, 26, 620, 0.5, 6)
			_shake(0.3)
		"canalizar":
			Sfx.play("acelerar", 1.3)
			energy_pop = 1.6
	_ftext(origin + Vector2(0, -70 if side == 0 else 60), GlyphArt.nombre(id).to_upper(), col, 44, 0.9)


# ------------------------------------------------------------- efectos ----

func _shake(a: float) -> void:
	trauma = minf(1.0, maxf(trauma, a) + a * 0.25)


func _stop(t: float) -> void:
	hitstop = maxf(hitstop, t)


func _flash(c: Color, a: float) -> void:
	if a >= flash_a:
		flash_col = c
		flash_a = a


func _vibrate(ms: int) -> void:
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _burst(p: Vector2, col: Color, n: int, speed: float, life: float, size: float, dir := Vector2.ZERO) -> void:
	for i in n:
		var d := Vector2.from_angle(randf() * TAU)
		if dir != Vector2.ZERO:
			d = (d + dir * 1.2).normalized()
		parts.append({"p": p, "v": d * speed * randf_range(0.25, 1.0), "life": 0.0,
				"max": life * randf_range(0.6, 1.2), "col": col.lerp(Color.WHITE, randf() * 0.5),
				"size": size * randf_range(0.6, 1.3), "grav": 900.0, "plus": false})


func _ftext(p: Vector2, text: String, col: Color, size: int, life := 0.9, dir := Vector2.ZERO) -> void:
	texts.append({"p": p, "v": Vector2(dir.x * 120.0 + randf_range(-30, 30), -150.0), "life": 0.0, "max": life,
			"text": text, "col": col, "size": size})


func _ring(p: Vector2, col: Color, r0: float, r1: float, life: float, w: float) -> void:
	rings.append({"p": p, "r0": r0, "r1": r1, "life": 0.0, "max": life, "col": col, "w": w})


func _slash(p: Vector2, ang: float, length: float, col: Color, life: float, w := 12.0) -> void:
	slashes.append({"p": p, "a": ang, "len": length, "life": 0.0, "max": life, "col": col, "w": w})


func _bolt(a: Vector2, b: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	var n := 9
	var nrm := (b - a).orthogonal().normalized()
	for i in n + 1:
		var k := float(i) / n
		var off := 0.0 if i == 0 or i == n else randf_range(-34, 34)
		pts.append(a.lerp(b, k) + nrm * off)
	bolts.append({"pts": pts, "life": 0.0, "max": randf_range(0.16, 0.26), "col": col, "w": randf_range(4.0, 9.0)})


func _bloom(p: Vector2, id: String, col: Color, r0: float, r1: float, life: float) -> void:
	blooms.append({"p": p, "id": id, "col": col, "r0": r0, "r1": r1, "life": 0.0, "max": life})


func _age(list: Array[Dictionary], dt: float) -> void:
	var i := list.size() - 1
	while i >= 0:
		list[i]["life"] += dt
		if list[i]["life"] >= list[i]["max"]:
			list.remove_at(i)
		i -= 1


func _update_fx(dt: float, real_dt: float) -> void:
	for p in parts:
		p["v"] = p["v"] * maxf(0.0, 1.0 - 2.2 * dt) + Vector2(0, float(p["grav"]) * dt)
		p["p"] += p["v"] * dt
	for t in texts:
		t["v"] = t["v"] * maxf(0.0, 1.0 - 3.0 * dt)
		t["p"] += t["v"] * dt
	_age(parts, dt)
	_age(texts, dt)
	_age(bolts, dt)
	_age(rings, dt)
	_age(slashes, dt)
	_age(blooms, dt)
	for m in motes:
		m["p"].y -= float(m["s"]) * real_dt
		if m["p"].y < -0.05:
			m["p"] = Vector2(randf(), 1.05)


func _ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)


func _draw_fx(ci: Node2D) -> void:
	for r in rings:
		var k: float = float(r["life"]) / float(r["max"])
		var c: Color = r["col"]
		ci.draw_arc(r["p"], lerpf(r["r0"], r["r1"], _ease_out(k)), 0, TAU, 40, Color(c, 1.0 - k),
				float(r["w"]) * (1.0 - k) + 1.0, true)
	for b in blooms:
		var k2: float = float(b["life"]) / float(b["max"])
		var c2: Color = b["col"]
		var rr := lerpf(b["r0"], b["r1"], _ease_out(k2))
		ci.draw_circle(b["p"], rr * 0.95, Color(c2, 0.16 * (1.0 - k2)))
		GlyphArt.draw_icon(ci, b["id"], b["p"], rr, Color(c2.lerp(Color.WHITE, 0.5 * (1.0 - k2)), 1.0 - k2 * k2),
				lerpf(9.0, 3.0, k2), true, k2 * 2.0)
	for s in slashes:
		var k3: float = float(s["life"]) / float(s["max"])
		var d := Vector2.from_angle(s["a"])
		var n := d.orthogonal()
		var half := float(s["len"]) * 0.5
		var c3: Color = s["col"]
		var head := lerpf(-half, half, _ease_out(k3 * 1.6))
		var tail := lerpf(-half, half, _ease_out(k3 * 1.6 - 0.45))
		var wd := float(s["w"]) * (1.0 - k3)
		var pc: Vector2 = s["p"]
		if head - tail < 4.0 or wd < 0.5:
			continue
		ci.draw_colored_polygon(PackedVector2Array([pc + d * tail, pc + d * (tail + head) * 0.5 + n * wd,
				pc + d * head, pc + d * (tail + head) * 0.5 - n * wd]), Color(c3, 1.0 - k3 * 0.6))
		ci.draw_line(pc + d * tail, pc + d * head, Color(1, 1, 1, 1.0 - k3), maxf(1.0, wd * 0.3), true)
	for b2 in bolts:
		var k4: float = float(b2["life"]) / float(b2["max"])
		var c4: Color = b2["col"]
		ci.draw_polyline(b2["pts"], Color(c4, (1.0 - k4) * 0.35), float(b2["w"]) * 3.0, true)
		ci.draw_polyline(b2["pts"], Color(c4.lerp(Color.WHITE, 0.6), 1.0 - k4), float(b2["w"]), true)
	for p in parts:
		var k5: float = float(p["life"]) / float(p["max"])
		var c5: Color = p["col"]
		var sz := float(p["size"]) * (1.0 - k5 * 0.7)
		var pp: Vector2 = p["p"]
		if p["plus"]:
			ci.draw_rect(Rect2(pp - Vector2(sz, sz * 0.3), Vector2(sz * 2.0, sz * 0.6)), Color(c5, 1.0 - k5))
			ci.draw_rect(Rect2(pp - Vector2(sz * 0.3, sz), Vector2(sz * 0.6, sz * 2.0)), Color(c5, 1.0 - k5))
		else:
			var vv: Vector2 = p["v"]
			var tail2 := vv * 0.035
			ci.draw_line(pp - tail2, pp, Color(c5, 1.0 - k5), sz, true)
	for t in texts:
		var k6: float = float(t["life"]) / float(t["max"])
		var pop := 1.0 + 0.9 * maxf(0.0, 1.0 - k6 * 7.0)
		var a := 1.0 - maxf(0.0, (k6 - 0.65) / 0.35)
		_text(ci, F_BIG, t["text"], t["p"], int(float(t["size"]) * pop), Color(t["col"], a), 1, int(float(t["size"]) * 0.22),
				Color(C_INK, a))


# --------------------------------------------------------------- dibujo ----

## align: 0 izquierda, 1 centro, 2 derecha.
func _text(ci: CanvasItem, font: Font, s: String, p: Vector2, size: int, col: Color, align := 0,
		outline := 0, ocol := Color.BLACK) -> void:
	var wd := 1200.0
	var pos := p
	var al := HORIZONTAL_ALIGNMENT_LEFT
	if align == 1:
		pos.x -= wd * 0.5
		al = HORIZONTAL_ALIGNMENT_CENTER
	elif align == 2:
		pos.x -= wd
		al = HORIZONTAL_ALIGNMENT_RIGHT
	if outline > 0:
		ci.draw_string_outline(font, pos, s, al, wd, size, outline, ocol)
	ci.draw_string(font, pos, s, al, wd, size, col)


func _rrect(ci: CanvasItem, r: Rect2, fill: Color, radius: float, border := Color(0, 0, 0, 0), bw := 0.0) -> void:
	_sb.bg_color = fill
	_sb.set_corner_radius_all(int(radius))
	_sb.set_border_width_all(int(bw))
	_sb.border_color = border
	_sb.anti_aliasing = true
	ci.draw_style_box(_sb, r)


## Barra inclinada estilo anime. `frac` 0..1.
func _slant(ci: CanvasItem, r: Rect2, frac: float, col: Color, sl := 14.0) -> void:
	frac = clampf(frac, 0.0, 1.0)
	if frac <= 0.001:
		return
	var w := (r.size.x - sl) * frac
	ci.draw_colored_polygon(PackedVector2Array([
		r.position + Vector2(sl, 0), r.position + Vector2(sl + w, 0),
		r.position + Vector2(w, r.size.y), r.position + Vector2(0, r.size.y)]), col)


func _draw_bg(ci: Node2D) -> void:
	var furia := combat != null and combat.furia and phase != Phase.TITLE
	var top := Color("050816")
	var mid := Color("121a3c") if not furia else Color("3a0f24")
	var bot := Color("060917")
	var m := 60.0
	var hy := arena_rect.position.y - 40.0
	ci.draw_polygon(PackedVector2Array([Vector2(-m, -m), Vector2(V.x + m, -m), Vector2(V.x + m, hy), Vector2(-m, hy)]),
			PackedColorArray([top, top, mid, mid]))
	ci.draw_polygon(PackedVector2Array([Vector2(-m, hy), Vector2(V.x + m, hy), Vector2(V.x + m, V.y + m), Vector2(-m, V.y + m)]),
			PackedColorArray([mid, mid, bot, bot]))
	# Ruinas al fondo con marcas de energía
	var glow := C_GLYPH if not furia else Color("ff5a5a")
	for i in 7:
		var px := V.x * (i + 0.5) / 7.0 + sin(i * 2.3) * 18.0
		var ph := 150.0 + 90.0 * absf(sin(i * 1.7 + 0.5))
		var pw := 46.0 + 14.0 * sin(i * 3.1)
		ci.draw_rect(Rect2(px - pw * 0.5, hy - ph, pw, ph + 40.0), Color("0b1230"))
		ci.draw_rect(Rect2(px - pw * 0.5 - 6.0, hy - ph - 10.0, pw + 12.0, 12.0), Color("111a3e"))
		var ga := 0.22 + 0.12 * sin(ui_t * 1.5 + i)
		ci.draw_line(Vector2(px, hy - ph + 26.0), Vector2(px, hy - 20.0), Color(glow, ga), 3.0)
		ci.draw_line(Vector2(px - 10.0, hy - ph * 0.6), Vector2(px + 10.0, hy - ph * 0.6), Color(glow, ga), 3.0)
	# Suelo: círculo de Glifos
	var c := arena_rect.get_center() + Vector2(0, 20.0)
	var rx := V.x * 0.52
	var ry := minf(arena_rect.size.y * 0.66, rx * 0.82)
	var sq := ry / rx
	ci.draw_set_transform(c, 0.0, Vector2(1.0, sq))
	ci.draw_circle(Vector2.ZERO, rx, Color("0d1530") if not furia else Color("2a0c1e"))
	ci.draw_circle(Vector2.ZERO, rx * 0.80, Color("131d44") if not furia else Color("35101f"))
	var pulse := 0.5 + 0.5 * sin(ui_t * (2.0 if not furia else 6.0))
	# Anillo de Glifos del anime: dos círculos con una banda de runas que gira
	GlyphArt.rune_band(ci, Vector2.ZERO, rx * 0.98, rx * 0.80, 30, Color(glow, 0.10 + 0.05 * pulse), 12.0, ui_t * 0.06, 7)
	GlyphArt.rune_band(ci, Vector2.ZERO, rx * 0.98, rx * 0.80, 30, Color(glow, 0.50 + 0.25 * pulse), 4.0, ui_t * 0.06, 7)
	ci.draw_arc(Vector2.ZERO, rx * 0.34, 0, TAU, 48, Color(glow, 0.20), 3.0, true)
	for i in 6:
		var a2 := -ui_t * 0.05 + TAU * i / 6.0
		ci.draw_line(Vector2.from_angle(a2) * rx * 0.34, Vector2.from_angle(a2) * rx * 0.80, Color(glow, 0.12), 3.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for mo in motes:
		var mp: Vector2 = mo["p"]
		var pos := Vector2(mp.x * V.x + sin(ui_t + float(mo["ph"])) * 12.0, mp.y * V.y)
		ci.draw_circle(pos, mo["r"], Color(glow, 0.18 + 0.12 * sin(ui_t * 2.0 + float(mo["ph"]))))


func _draw_hud(ci: Node2D) -> void:
	if combat == null:
		return
	var px := 28.0
	var bw := V.x - px * 2.0
	# ---- Panel de arriba: rival ----
	ci.draw_polygon(PackedVector2Array([Vector2(-40, -40), Vector2(V.x + 40, -40), Vector2(V.x + 40, top_h + 30), Vector2(-40, top_h + 30)]),
			PackedColorArray([Color(C_INK, 0.92), Color(C_INK, 0.92), Color(C_INK, 0.0), Color(C_INK, 0.0)]))
	var y := top_pad
	_fighter_bars(ci, 1, Vector2(px, y), bw, false)
	# Aviso del Glifo rival
	var by := top_pad + 146.0
	if combat.rival_pending != "" and phase == Phase.FIGHT:
		var id := combat.rival_pending
		var k := clampf(combat.rival_pending_t / combat.rival_pending_total, 0.0, 1.0)
		var blink := 0.5 + 0.5 * sin(ui_t * 22.0)
		var r := Rect2(px, by, bw, 54.0)
		_rrect(ci, r, Color("ff2a3c").lerp(Color("7a0010"), blink * 0.6), 10.0, Color.WHITE, 3.0)
		ci.draw_rect(Rect2(r.position.x + 6.0, r.end.y - 10.0, (r.size.x - 12.0) * k, 5.0), Color.WHITE)
		GlyphArt.draw_icon(ci, id, r.position + Vector2(34.0, 24.0), 20.0, Color.WHITE, 3.0)
		_text(ci, F_BIG, "¡RIVAL PREPARA  " + GlyphArt.nombre(id).to_upper() + "!", r.position + Vector2(r.size.x * 0.5 + 16.0, 36.0),
				34, Color.WHITE, 1, 6, C_INK)
	# Tiempo y furia
	var tsec := int(combat.time)
	var tcol := Color("c8d6f0")
	if combat.furia:
		tcol = Color("ff5a5a").lerp(Color.WHITE, 0.5 + 0.5 * sin(ui_t * 10.0))
	_text(ci, F_UI, "%d:%02d" % [tsec / 60, tsec % 60], Vector2(V.x - px, top_pad + 40.0), 34, tcol, 2, 6, C_INK)
	if combat.furia:
		_text(ci, F_BIG, "FURIA  x%.1f" % combat.furia_mult(), Vector2(V.x - px - 96.0, top_pad + 40.0), 30,
				Color("ff5a5a"), 2, 6, C_INK)

	# ---- Panel de abajo: tú ----
	var py := y_pname - 56.0
	ci.draw_polygon(PackedVector2Array([Vector2(-40, py - 40.0), Vector2(V.x + 40, py - 40.0), Vector2(V.x + 40, py + 30.0), Vector2(-40, py + 30.0)]),
			PackedColorArray([Color(C_INK, 0.0), Color(C_INK, 0.0), Color(C_PANEL, 0.96), Color(C_PANEL, 0.96)]))
	ci.draw_rect(Rect2(-40, py + 30.0, V.x + 80, V.y - py + 40.0), Color(C_PANEL, 0.96))
	_fighter_bars(ci, 0, Vector2(px, y_pname - 46.0), bw, true)

	# Energía: la barra es el guantelete del Cruzante (docs/referencias/kai_guantelete.jpg):
	# armazón de acero azulado con paneles de luz azul.
	var e := combat.energy
	var emax: int = Balance.ENERGIA["max"]
	var ex := px
	var ew := bw - 142.0
	var house := Rect2(ex, y_energy + 2.0, ew, 52.0)
	_rrect(ci, house.grow(3.0), C_INK, 17.0)
	_rrect(ci, house, C_STEEL, 14.0, C_STEEL_EDGE, 3.0)
	_rrect(ci, house.grow(-7.0), Color("0a111f"), 9.0)
	for bx in [house.position.x + 10.0, house.end.x - 10.0]:
		for byy in [house.position.y + 10.0, house.end.y - 10.0]:
			ci.draw_circle(Vector2(bx, byy), 2.2, Color("9dbbe0"))
	var inner := house.grow(-11.0)
	var seg := inner.size.x / emax
	for i in emax:
		var r2 := Rect2(inner.position.x + i * seg + 2.0, inner.position.y, seg - 4.0, inner.size.y)
		_rrect(ci, r2, Color("122036"), 5.0)
		var f := clampf(e - i, 0.0, 1.0)
		if f >= 1.0:
			_rrect(ci, r2.grow(3.0 * energy_pop), C_ENERGY, 5.0)
			_rrect(ci, r2.grow(-4.0), Color(1, 1, 1, 0.10), 3.0, Color("c2f0ff"), 2.0)
		elif f > 0.0:
			var part := r2
			part.size.x = maxf(4.0, r2.size.x * f)
			_rrect(ci, part, Color(C_ENERGY.darkened(0.55), 0.95), 5.0)
	# Núcleo del guantelete con la energía disponible
	var core := Vector2(ex + ew + 40.0, y_energy + 28.0)
	ci.draw_circle(core, 33.0 + 3.0 * energy_pop, C_INK)
	ci.draw_circle(core, 30.0 + 3.0 * energy_pop, C_STEEL)
	ci.draw_arc(core, 30.0 + 3.0 * energy_pop, 0, TAU, 32, C_STEEL_EDGE, 3.0, true)
	ci.draw_circle(core, 22.0, Color("0a111f"))
	ci.draw_arc(core, 22.0, 0, TAU, 32, Color(C_ENERGY, 0.9), 2.0, true)
	_text(ci, F_UI, "%d" % int(floor(e + 0.001)), core + Vector2(0, 14.0), 40, Color("c2f0ff"), 1, 6, C_INK)
	if combat.channel_t > 0.0:
		var chp := 0.5 + 0.5 * sin(ui_t * 12.0)
		_rrect(ci, house.grow(5.0 + 2.0 * chp), Color(0, 0, 0, 0), 18.0, Color(GlyphArt.color("canalizar"), 0.55 + 0.4 * chp), 3.0)
		_text(ci, F_UI, "ENERGÍA x%s  ·  %.1f" % [GlyphArt._num(combat.channel_mult), combat.channel_t], Vector2(ex + 6.0, y_energy - 3.0), 18,
				Color("c2f0ff"))
	else:
		_text(ci, F_UI, "ENERGÍA", Vector2(ex + 6.0, y_energy - 3.0), 16, Color(C_ENERGY, 0.9))
	# Siguiente Glifo
	var nx := combat.next_card()
	if nx != "":
		var nc := Vector2(V.x - px - 30.0, y_energy + 28.0)
		ci.draw_circle(nc, 27.0, Color("0d1428"))
		GlyphArt.draw_icon(ci, nx, nc, 23.0, Color(GlyphArt.color(nx), 0.9), 2.5)
		_text(ci, F_UI, "SIGUE", nc + Vector2(0, -32.0), 16, Color("93a3c8"), 1)

	# Cartas de Glifos
	for i in 3:
		_draw_card(ci, i)


func _fighter_bars(ci: CanvasItem, i: int, p: Vector2, bw: float, is_player: bool) -> void:
	var x: Combat.Fighter = combat.f[i]
	var col: Color = side_col[i]
	var sh := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 7.0 * hp_shake[i]
	_text(ci, F_BIG, String(x.cfg["nombre"]).to_upper(), p + Vector2(4.0, 40.0), 44, col, 0, 8, C_INK)
	_text(ci, F_UI, "TU KÓDEX" if is_player else "KÓDEX RIVAL", p + Vector2(8.0 + F_BIG.get_string_size(String(x.cfg["nombre"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x + 10.0, 38.0),
			18, Color("93a3c8"))
	# Vida
	var r := Rect2(p + Vector2(0, 54.0) + sh, Vector2(bw, 36.0))
	_slant(ci, r.grow(4.0), 1.0, C_INK)
	_slant(ci, r, 1.0, Color("16203f"))
	_slant(ci, r, ghost_hp[i], Color(1, 1, 1, 0.85))
	var low := x.frac() < 0.3
	var hc := col if not low else Color("ff3b3b").lerp(Color.WHITE, 0.35 + 0.35 * sin(ui_t * 12.0))
	_slant(ci, r, disp_hp[i], hc)
	_slant(ci, Rect2(r.position + Vector2(3.0, 3.0), Vector2(r.size.x - 3.0, 8.0)), disp_hp[i], Color(1, 1, 1, 0.35), 3.0)
	_text(ci, F_UI, "%d" % int(ceil(x.hp)), r.position + Vector2(r.size.x - 22.0, 29.0), 32, Color.WHITE, 2, 7, C_INK)
	# Especial
	var r2 := Rect2(p + Vector2(0, 100.0), Vector2(bw - 250.0, 16.0))
	_slant(ci, r2.grow(3.0), 1.0, C_INK, 8.0)
	_slant(ci, r2, 1.0, Color("131c36"), 8.0)
	var full := x.special >= 100.0
	var scol := Color("b9a7ff") if not full else Color.WHITE.lerp(col, 0.5 + 0.5 * sin(ui_t * 14.0))
	_slant(ci, r2, x.special / 100.0, scol, 8.0)
	var label := "ESPECIAL" if not full else "¡ESPECIAL LISTO!"
	_text(ci, F_UI, label, Vector2(r2.end.x + 12.0, r2.position.y + 16.0), 20, scol if full else Color("93a3c8"))
	# Estados activos (a la derecha del nombre)
	var cx := p.x + bw - (22.0 if is_player else 124.0)
	var chips := [["escudo", x.shield_t], ["contraataque", x.counter_t], ["aturdir", x.stun_t], ["quebrar", x.broken_t],
			["debilitar", x.weak_t], ["acelerar", x.haste_t]]
	var shown := 0
	for ch in chips:
		var tleft: float = ch[1]
		if tleft <= 0.0 or shown >= 3:
			continue
		shown += 1
		var cc := GlyphArt.color(ch[0])
		var c := Vector2(cx, p.y + 24.0)
		ci.draw_circle(c, 23.0, Color(C_INK, 0.9))
		GlyphArt.draw_icon(ci, ch[0], c, 19.0, cc, 2.5)
		_text(ci, F_UI, "%.1f" % tleft, c + Vector2(-30.0, 8.0), 22, cc, 2, 5, C_INK)
		cx -= 104.0


func _card_hint(id: String) -> Array:
	var me: Combat.Fighter = combat.f[0]
	var foe: Combat.Fighter = combat.f[1]
	var charging := foe.state == Combat.St.SP_CHARGE
	var threat := charging or combat.rival_pending in ["rayo", "remate", "aturdir"]
	if combat.blocked_card(id):
		return ["ESTÁS QUEBRADO", Color("ff7b7b")]
	match id:
		"escudo", "contraataque":
			if threat and me.shield_t <= 0.0 and me.counter_t <= 0.0:
				return ["¡AHORA!", Color.WHITE]
		"debilitar":
			if (charging or combat.rival_pending in ["rayo", "remate"]) and me.shield_t <= 0.0 and me.counter_t <= 0.0 \
					and foe.weak_t <= 0.0:
				return ["¡AHORA!", Color.WHITE]
		"quebrar":
			if foe.broken_t <= 0.0 and (foe.shield_t > 0.0 or foe.haste_t > 0.0 or combat.rival_pending in ["escudo", "curar"]):
				return ["¡AHORA!", Color.WHITE]
		"sobrecarga":
			if me.special >= 100.0 or me.state in [Combat.St.SP_CHARGE, Combat.St.SP_DASH]:
				return ["ESPECIAL YA LLENO", Color("ff7b7b")]
		"drenar":
			if foe.shield_t > 0.0:
				return ["RIVAL CON ESCUDO", Color("ff7b7b")]
		"aturdir":
			if charging:
				return ["¡CÓRTALO!", Color.WHITE]
		"remate":
			if foe.shield_t > 0.0:
				return ["RIVAL CON ESCUDO", Color("ff7b7b")]
			var g: Dictionary = Balance.GLIFOS["remate"]
			if foe.stun_t > 0.0 or foe.frac() < float(g["vida_debil"]):
				return ["¡DAÑO x%s!" % GlyphArt._num(g["mult_si_debil"]), Color("fff06a")]
		"rayo":
			if foe.shield_t > 0.0:
				return ["RIVAL CON ESCUDO", Color("ff7b7b")]
	return []


func _draw_card(ci: CanvasItem, i: int) -> void:
	if i >= combat.hand.size():
		return
	var id := combat.hand[i]
	var col := GlyphArt.color(id)
	var cost := combat.cost(id)
	var ok := combat.energy >= float(cost) and not combat.blocked_card(id)
	var a := _ease_out(card_anim[i])
	var r := card_rects[i]
	r.position.y += (1.0 - a) * 120.0
	r.position.x += sin(card_deny[i] * 22.0) * 10.0 * card_deny[i]
	var hint := _card_hint(id) if phase == Phase.FIGHT else []
	var urgent := not hint.is_empty() and ok and (hint[1] as Color) != Color("ff7b7b")
	if ok:
		var pul := 0.5 + 0.5 * sin(ui_t * (5.0 if not urgent else 16.0) + i)
		r.position.y -= 8.0 + (10.0 * pul if urgent else 0.0)
		_rrect(ci, r.grow(7.0 + 4.0 * pul), Color(col if not urgent else Color.WHITE, 0.20 + 0.25 * pul), 22.0)
	_rrect(ci, r, Color("0f1830") if ok else Color("0a0f1e"), 16.0, Color(col, 1.0 if ok else 0.35), 4.0)
	var mod := 1.0 if ok else 0.4
	var c := r.position + Vector2(r.size.x * 0.5, 92.0)
	ci.draw_circle(c, 62.0, Color(col, 0.13 * mod))
	GlyphArt.draw_icon(ci, id, c, 56.0, col if ok else col.darkened(0.62), 5.0, true, ui_t * 0.4 if ok else 0.0)
	_text(ci, F_BIG, GlyphArt.nombre(id).to_upper(), r.position + Vector2(r.size.x * 0.5, 190.0), 30 if GlyphArt.nombre(id).length() < 10 else (27 if GlyphArt.nombre(id).length() < 11 else 25),
			Color(1, 1, 1, 0.5 + 0.5 * mod), 1, 6, C_INK)
	_text(ci, F_UI, GlyphArt.efecto(id), r.position + Vector2(r.size.x * 0.5, 218.0), 20, Color(col.lerp(Color.WHITE, 0.4), 0.5 + 0.5 * mod), 1)
	# Cuánto falta para poder pagarlo
	if not ok:
		var k := clampf(combat.energy / float(cost), 0.0, 1.0)
		ci.draw_rect(Rect2(r.position.x + 10.0, r.end.y - 12.0, (r.size.x - 20.0) * k, 5.0), Color(C_ENERGY, 0.8))
	# Costo
	var bc := r.position + Vector2(30.0, 30.0)
	var bcol := C_ENERGY if ok else Color("5b5a80")
	ci.draw_colored_polygon(PackedVector2Array([bc + Vector2(0, -30), bc + Vector2(30, 0), bc + Vector2(0, 30), bc + Vector2(-30, 0)]), C_INK)
	ci.draw_colored_polygon(PackedVector2Array([bc + Vector2(0, -24), bc + Vector2(24, 0), bc + Vector2(0, 24), bc + Vector2(-24, 0)]), bcol)
	_text(ci, F_UI, str(cost), bc + Vector2(0, 13.0), 38, C_INK, 1)
	# Pista
	if not hint.is_empty():
		var hcol: Color = hint[1]
		var hr := Rect2(r.position.x + 6.0, r.position.y - 30.0, r.size.x - 12.0, 34.0)
		_rrect(ci, hr, Color(C_INK, 0.92), 8.0, hcol, 2.0)
		_text(ci, F_BIG, hint[0], hr.position + Vector2(hr.size.x * 0.5, 26.0), 24 if String(hint[0]).length() < 12 else 19, hcol, 1)


func _draw_over(ci: Node2D) -> void:
	if flash_a > 0.0:
		ci.draw_rect(Rect2(-60, -60, V.x + 120, V.y + 120), Color(flash_col, flash_a))
	var cx := V.x * 0.5
	var cy := V.y * 0.5
	if furia_t >= 0.0 and furia_t < 1.6 and phase == Phase.FIGHT:
		var k := furia_t / 1.6
		var a := 1.0 - maxf(0.0, (k - 0.7) / 0.3)
		var sc := 1.0 + 1.2 * maxf(0.0, 1.0 - k * 8.0)
		ci.draw_rect(Rect2(-60, cy - 90, V.x + 120, 150), Color(0.5, 0, 0.05, 0.6 * a))
		_text(ci, F_BIG, "¡FURIA!", Vector2(cx, cy + 20), int(110 * sc), Color(1, 0.35, 0.35, a), 1, 14, Color(C_INK, a))
		_text(ci, F_UI, "TODOS LOS GOLPES DUELEN MÁS", Vector2(cx, cy + 52), 24, Color(1, 1, 1, a), 1, 6, Color(C_INK, a))
	match phase:
		Phase.TITLE:
			ci.draw_rect(Rect2(-60, -60, V.x + 120, V.y + 120), Color(C_INK, 0.86))
			var rc := Vector2(cx, cy - 262.0)
			GlyphArt.rune_band(ci, rc, 304.0, 264.0, 30, Color(C_GLYPH, 0.12), 12.0, ui_t * 0.08, 3)
			GlyphArt.rune_band(ci, rc, 304.0, 264.0, 30, Color(C_GLYPH, 0.75), 4.0, ui_t * 0.08, 3)
			_text(ci, F_BIG, "KÓDEX", Vector2(cx, cy - 300), 190, C_VOLT, 1, 20, C_INK)
			_text(ci, F_UI, "PROTOTIPO DE COMBATE", Vector2(cx, cy - 250), 30, Color("c8d6f0"), 1)
			_text(ci, F_BIG, "VOLTRION", Vector2(cx, cy - 130), 64, C_VOLT, 1, 10, C_INK)
			_text(ci, F_UI, "TU KÓDEX", Vector2(cx, cy - 98), 22, Color("93a3c8"), 1)
			var lines := [
				"Los Kódex pelean solos.",
				"Tú eres el Cruzante: toca un Glifo para lanzarlo.",
				"Cada Glifo gasta energía. La energía se recarga sola.",
				"Mira los avisos del rival y reacciona a tiempo.",
				"Antes de pelear eliges rival, dificultad y tu mazo.",
			]
			for i in lines.size():
				_text(ci, F_UI, lines[i], Vector2(cx, cy + 96 + i * 42), 27, Color("e2ecff"), 1, 5, C_INK)
			var pul := 0.6 + 0.4 * sin(ui_t * 5.0)
			_text(ci, F_BIG, "TOCA PARA EMPEZAR", Vector2(cx, cy + 370), 70, Color(1, 1, 1, pul), 1, 10, C_INK)
			_text(ci, F_UI, "v0.5 · Arma tu mazo, elige rival y dificultad", Vector2(cx, V.y - bottom_pad - 12.0), 20, Color("7388ad"), 1)
		Phase.PREP:
			ci.draw_rect(Rect2(-60, -60, V.x + 120, V.y + 120), Color(C_INK, 0.975))
			prep.draw(ci)
		Phase.INTRO:
			var k2 := phase_t / 1.25
			var a2 := 1.0 - maxf(0.0, (k2 - 0.75) / 0.25)
			var sc2 := 1.0 + 1.5 * maxf(0.0, 1.0 - k2 * 6.0)
			ci.draw_rect(Rect2(-60, cy - 110, V.x + 120, 170), Color(C_INK, 0.7 * a2))
			_text(ci, F_BIG, "¡PELEA!", Vector2(cx, cy + 30), int(150 * sc2), Color(C_VOLT, a2), 1, 16, Color(C_INK, a2))
		Phase.KO:
			var k3 := clampf(phase_t / 0.5, 0.0, 1.0)
			var sc3 := 1.0 + 2.0 * (1.0 - _ease_out(k3))
			var s := "¡K.O.!" if combat.f[0].state == Combat.St.KO or combat.f[1].state == Combat.St.KO else "¡TIEMPO!"
			_text(ci, F_BIG, s, Vector2(cx, cy + 40), int(170 * sc3), Color.WHITE, 1, 20, C_INK)
		Phase.END:
			var a3 := clampf(phase_t / 0.35, 0.0, 1.0)
			ci.draw_rect(Rect2(-60, -60, V.x + 120, V.y + 120), Color(C_INK, 0.84 * a3))
			var title := "¡VICTORIA!" if result_won else "DERROTA"
			var tcol := C_VOLT if result_won else Color("ff4d5e")
			var sc4 := 1.0 + 1.0 * (1.0 - _ease_out(clampf(phase_t / 0.4, 0.0, 1.0)))
			_text(ci, F_BIG, title, Vector2(cx, cy - 250), int(150 * sc4), Color(tcol, a3), 1, 18, Color(C_INK, a3))
			var n0 := String(combat.f[0].cfg["nombre"])
			var n1 := String(combat.f[1].cfg["nombre"])
			var sub := "%s venció a %s" % ([n0, n1] if result_won else [n1, n0])
			_text(ci, F_UI, sub + "  ·  " + String(combat.dif["nombre"]), Vector2(cx, cy - 190), 32, Color(1, 1, 1, a3), 1)
			var box := Rect2(cx - 290, cy - 158, 580, 340)
			_rrect(ci, box, Color(0.09, 0.07, 0.18, 0.95 * a3), 18.0, Color(tcol, 0.8 * a3), 3.0)
			var tsec := int(combat.time)
			var rows := [
				["Tiempo", "%d:%02d" % [tsec / 60, tsec % 60]],
				["Vida de " + n0, "%d" % int(ceil(combat.f[0].hp))],
				["Vida de " + n1, "%d" % int(ceil(combat.f[1].hp))],
				["Glifos lanzados", "%d" % int(combat.stats["glifos"])],
				["Daño con Glifos", "%d" % int(combat.stats["dano_glifos"])],
				["Daño evitado", "%d" % int(combat.stats["bloqueado"])],
			]
			for i in rows.size():
				var yy := box.position.y + 58.0 + i * 50.0
				_text(ci, F_UI, rows[i][0], Vector2(box.position.x + 36.0, yy), 30, Color(0.81, 0.78, 0.93, a3))
				_text(ci, F_UI, rows[i][1], Vector2(box.end.x - 36.0, yy), 34, Color(1, 1, 1, a3), 2)
			var pul2 := 0.5 + 0.5 * sin(ui_t * 5.0)
			var br := again_rect.grow(4.0 * pul2)
			_rrect(ci, br.grow(8.0), Color(C_VOLT, 0.25 * a3 * pul2), 30.0)
			_rrect(ci, br, Color(C_VOLT, a3), 24.0, Color(1, 1, 1, a3), 4.0)
			_text(ci, F_BIG, "OTRA VEZ", br.position + Vector2(br.size.x * 0.5, br.size.y * 0.5 + 26.0), 72, Color(C_INK, a3), 1)
			var cr := change_rect
			_rrect(ci, cr, Color(0.06, 0.09, 0.19, a3), 18.0, Color(C_GLYPH, 0.9 * a3), 3.0)
			_text(ci, F_BIG, "CAMBIAR", cr.position + Vector2(cr.size.x * 0.5, 44.0), 40, Color(C_GLYPH, a3), 1)
			_text(ci, F_UI, "rival, dificultad o mazo", cr.position + Vector2(cr.size.x * 0.5, 68.0), 18, Color(0.58, 0.64, 0.78, a3), 1)
