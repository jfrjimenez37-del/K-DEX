class_name Combat
extends RefCounted
## Motor de la pelea. No dibuja nada: solo lleva las reglas y avisa de lo que
## pasa con una lista de eventos (`events`) que la pantalla lee cada cuadro.
## Así la misma pelea se puede simular miles de veces sin pantalla (tests/sim.gd).
## Todos los números vienen de res://balance.gd.

const ARENA := Vector2(600.0, 520.0)   # tamaño lógico de la arena
const ALCANCE := 215.0                 # distancia a la que un golpe llega
const LADO := 185.0                    # el atacante se planta a un lado del rival, no encima

## Glifos de protección: un Kódex "quebrado" no los puede usar.
const PROTECCION := ["escudo", "curar", "contraataque"]

enum St { CIRCLE, APPROACH, WINDUP, RECOVER, RETREAT, DODGE, STUN, SP_CHARGE, SP_DASH, KO }


class Fighter:
	var side: int                      # 0 = jugador (Voltrion), 1 = rival
	var cfg: Dictionary
	var hp: float
	var hp_max: float
	var special := 0.0                 # 0..100
	var pos: Vector2
	var home: Vector2
	var wander: Vector2
	var wander_t := 0.0
	var state: int = St.CIRCLE
	var t := 0.0                       # tiempo en el estado actual
	var atk_cd := 1.0
	var shield_t := 0.0
	var haste_t := 0.0
	var haste_mult := 1.0
	var stun_t := 0.0
	var counter_t := 0.0
	var weak_t := 0.0                  # "debilitado": hace menos daño
	var weak_mult := 1.0
	var broken_t := 0.0                # "quebrado": no puede curarse ni protegerse
	var dodge_dir := Vector2.ZERO
	var dash_from := Vector2.ZERO
	var atk_side := 1.0                # por qué lado ataca (-1 izquierda, 1 derecha)

	func haste() -> float:
		return haste_mult if haste_t > 0.0 else 1.0

	func frac() -> float:
		return clampf(hp / hp_max, 0.0, 1.0)


var rng := RandomNumberGenerator.new()
var f: Array[Fighter] = []
var time := 0.0
var over := false
var winner := -1                       # 0 jugador, 1 rival
var furia := false
var events: Array[Dictionary] = []

# Lo elegido antes de pelear
var rival_id := ""
var dif_id := ""
var rcfg: Dictionary = {}              # números del Cruzante rival
var dif: Dictionary = {}               # multiplicadores del nivel de dificultad

# Jugador
var energy := 0.0
var channel_t := 0.0                   # Canalizar: la energía se recarga más rápido
var channel_mult := 1.0
var hand: Array[String] = []
var queue: Array[String] = []

# Cruzante rival
var rival_queue: Array[String] = []
var rival_cd := 0.0
var rival_pending := ""
var rival_pending_t := 0.0
var rival_pending_total := 1.0

# Estadísticas para la pantalla final
var stats := {"glifos": 0, "dano_glifos": 0.0, "bloqueado": 0.0, "devuelto": 0.0}


## `setup` dice contra quién, en qué nivel y con qué mazo:
##   {"rival": "pantorma", "dificultad": "facil", "mazo": [8 Glifos]}
## Lo que falte (o no exista) se rellena con lo primero de balance.gd.
func _init(seed_value: int = -1, setup: Dictionary = {}) -> void:
	if seed_value < 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	rival_id = String(setup.get("rival", ""))
	if not Balance.RIVALES.has(rival_id):
		rival_id = Balance.RIVALES_ORDEN[0]
	dif_id = String(setup.get("dificultad", ""))
	if not Balance.DIFICULTAD.has(dif_id):
		dif_id = Balance.DIFICULTAD_ORDEN[0]
	rcfg = Balance.RIVALES[rival_id]["cruzante"]
	dif = Balance.DIFICULTAD[dif_id]
	f = [_make(0, Balance.VOLTRION), _make(1, Balance.RIVALES[rival_id]["kodex"])]
	energy = float(Balance.ENERGIA["inicial"])
	var deck: Array[String] = []
	var chosen: Variant = setup.get("mazo", [])
	if chosen is Array:
		for c in chosen:
			if Balance.GLIFOS.has(String(c)):
				deck.append(String(c))
	if deck.size() <= Balance.MANO:
		deck.clear()
		for c in Balance.MAZO_INICIAL:
			deck.append(c)
	_shuffle(deck)
	# El Remate nunca sale en la primera mano: es el golpe para cerrar, no para abrir.
	for i in mini(Balance.MANO, deck.size()):
		if deck[i] == "remate":
			var j := rng.randi_range(Balance.MANO, deck.size() - 1)
			var tmp := deck[i]
			deck[i] = deck[j]
			deck[j] = tmp
	for i in Balance.MANO:
		hand.append(deck.pop_front())
	queue = deck
	for c in rcfg["mazo"]:
		rival_queue.append(c)
	_shuffle(rival_queue)
	if rival_queue.size() > 1 and rival_queue[0] == "remate":
		rival_queue.append(rival_queue.pop_front())
	rival_cd = float(rcfg["primera_espera"]) * float(dif["espera"])


func _make(side: int, cfg: Dictionary) -> Fighter:
	var x := Fighter.new()
	x.side = side
	x.cfg = cfg
	x.hp_max = float(cfg["vida"])
	x.hp = x.hp_max
	x.home = Vector2(ARENA.x * 0.5, ARENA.y * (0.76 if side == 0 else 0.24))
	x.pos = x.home
	x.atk_cd = rng.randf_range(0.6, 1.2)
	return x


func _shuffle(a: Array[String]) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := a[i]
		a[i] = a[j]
		a[j] = tmp


func next_card() -> String:
	return queue[0] if not queue.is_empty() else ""


func cost(id: String) -> int:
	return int(Balance.GLIFOS[id]["costo"])


func can_play(i: int) -> bool:
	if over or i < 0 or i >= hand.size() or energy < float(cost(hand[i])):
		return false
	return not blocked_card(hand[i])


## true si ese Glifo no se puede lanzar ahora porque Voltrion está "quebrado".
func blocked_card(id: String) -> bool:
	return f[0].broken_t > 0.0 and id in PROTECCION


func furia_mult() -> float:
	var p: Dictionary = Balance.PELEA
	if time < float(p["furia_inicio"]):
		return 1.0
	return float(p["furia_mult"]) + (time - float(p["furia_inicio"])) * float(p["furia_extra_por_seg"])


## El jugador toca el Glifo `i` de su mano. Devuelve false si no alcanza la energía.
func play_card(i: int) -> bool:
	if not can_play(i):
		return false
	var id := hand[i]
	energy -= float(cost(id))
	queue.append(id)
	hand[i] = queue.pop_front()
	stats["glifos"] += 1
	events.append({"type": "glyph", "side": 0, "id": id, "slot": i})
	_apply_glyph(0, id, Balance.GLIFOS[id])
	return true


func step(dt: float) -> void:
	if over:
		return
	time += dt
	if not furia and furia_mult() > 1.0:
		furia = true
		events.append({"type": "furia"})
	var recarga := float(Balance.ENERGIA["recarga_por_seg"])
	if channel_t > 0.0:
		recarga *= channel_mult
		channel_t = maxf(0.0, channel_t - dt)
	energy = minf(float(Balance.ENERGIA["max"]), energy + recarga * dt)
	_step_rival(dt)
	for x in f:
		_step_fighter(x, f[1 - x.side], dt)
		if over:
			return
	_separate(dt)
	if time >= float(Balance.PELEA["tiempo_max"]):
		winner = 0 if f[0].frac() >= f[1].frac() else 1
		over = true
		events.append({"type": "timeout", "winner": winner})


## Empuja suavemente a los Kódex para que nunca queden uno encima del otro.
func _separate(dt: float) -> void:
	var a := f[0]
	var b := f[1]
	var d := a.pos - b.pos
	if absf(d.y) > 110.0 or absf(d.x) >= 155.0:
		return
	var dir := signf(d.x) if absf(d.x) > 1.0 else a.atk_side
	var push := (155.0 - absf(d.x)) * 0.5 * minf(1.0, dt * 12.0) * dir
	a.pos.x += push
	b.pos.x -= push
	_clamp(a)
	_clamp(b)


# ----------------------------------------------------------- Cruzante rival --

func _step_rival(dt: float) -> void:
	var r: Dictionary = rcfg
	if rival_pending != "":
		rival_pending_t -= dt
		if rival_pending_t <= 0.0:
			var id := rival_pending
			rival_pending = ""
			events.append({"type": "glyph", "side": 1, "id": id})
			_apply_glyph(1, id, r["glifos"][id])
			rival_cd = rng.randf_range(float(r["espera_min"]), float(r["espera_max"])) * float(dif["espera"])
		return
	rival_cd -= dt
	if rival_cd > 0.0:
		return
	# Toma el siguiente Glifo de su mazo; se salta Curar si no lo necesita.
	var id2 := ""
	for k in rival_queue.size():
		var c: String = rival_queue[0]
		rival_queue.append(rival_queue.pop_front())
		if c == "curar" and f[1].frac() > float(r["curar_solo_bajo"]):
			continue
		id2 = c
		break
	if id2 == "":
		rival_cd = 1.0
		return
	rival_pending = id2
	rival_pending_total = (float(r["aviso_remate"]) if id2 == "remate" else float(r["aviso"])) * float(dif["aviso"])
	rival_pending_t = rival_pending_total
	events.append({"type": "telegraph", "id": id2, "t": rival_pending_total})


# ------------------------------------------------------------------ Glifos --

func _apply_glyph(side: int, id: String, g: Dictionary) -> void:
	var own := f[side]
	var foe := f[1 - side]
	# Un Kódex "quebrado" no puede protegerse ni curarse: el Glifo se pierde.
	if own.broken_t > 0.0 and id in PROTECCION:
		events.append({"type": "fizzle", "who": side, "id": id})
		return
	match id:
		"rayo":
			_deal(own, foe, float(g["dano"]), "rayo")
		"escudo":
			own.shield_t = float(g["duracion"])
		"curar":
			var amt := minf(own.hp_max - own.hp, own.hp_max * float(g["porcentaje"]))
			own.hp += amt
			events.append({"type": "heal", "who": side, "amt": amt})
		"acelerar":
			own.haste_t = float(g["duracion"])
			own.haste_mult = float(g["mult"])
		"aturdir":
			_stun(foe, float(g["duracion"]), true)
		"contraataque":
			own.counter_t = float(g["duracion"])
		"remate":
			var dmg := float(g["dano"])
			var weak := foe.stun_t > 0.0 or foe.frac() < float(g["vida_debil"])
			if weak:
				dmg *= float(g["mult_si_debil"])
			_deal(own, foe, dmg, "remate", weak and float(g["mult_si_debil"]) > 1.0)
		"drenar":
			var before := foe.hp
			_deal(own, foe, float(g["dano"]), "drenar")
			var got := (before - foe.hp) * float(g["cura_mult"])
			if got > 0.0 and own.state != St.KO:
				var amt2 := minf(own.hp_max - own.hp, got)
				own.hp += amt2
				events.append({"type": "heal", "who": side, "amt": amt2})
		"sobrecarga":
			own.special = minf(100.0, own.special + float(g["especial"]))
			if own.state == St.CIRCLE:
				own.atk_cd = minf(own.atk_cd, 0.25)   # lo suelta enseguida
		"debilitar":
			foe.weak_t = float(g["duracion"])
			foe.weak_mult = float(g["mult"])
		"quebrar":
			foe.shield_t = 0.0
			foe.haste_t = 0.0
			foe.counter_t = 0.0
			foe.broken_t = float(g["duracion"])
		"canalizar":
			channel_t = float(g["duracion"])
			channel_mult = float(g["mult"])


# ------------------------------------------------------------ Daño y estados --

## Único sitio donde se quita vida. `kind`: basic, special, rayo, remate, drenar, counter.
func _deal(src: Fighter, dst: Fighter, amount: float, kind: String, big := false) -> void:
	if over or dst.state == St.KO:
		return
	amount *= furia_mult()
	if kind != "counter":
		if src.weak_t > 0.0:
			amount *= src.weak_mult          # debilitado
		if src.side == 1:
			amount *= float(dif["dano"])     # nivel de dificultad
	var from_glyph := kind in ["rayo", "remate", "drenar"]
	if kind != "counter" and dst.counter_t > 0.0:
		dst.counter_t = 0.0
		var cg: Dictionary = Balance.GLIFOS["contraataque"]
		events.append({"type": "counter", "who": dst.side, "kind": kind})
		if dst.side == 0:
			stats["devuelto"] += amount * float(cg["devuelve_mult"])
			stats["bloqueado"] += amount
		_deal(dst, src, amount * float(cg["devuelve_mult"]) / furia_mult(), "counter")
		if not over:
			_stun(src, float(cg["tambaleo"]), false)
		return
	if dst.shield_t > 0.0:
		events.append({"type": "blocked", "who": dst.side, "kind": kind})
		if dst.side == 0:
			stats["bloqueado"] += amount
		return
	dst.hp -= amount
	if src.side == 0 and (from_glyph or kind == "counter"):
		stats["dano_glifos"] += amount
	dst.special = minf(100.0, dst.special + float(dst.cfg["especial_por_recibir"]))
	events.append({"type": "hit", "src": src.side, "dst": dst.side, "dmg": amount,
			"kind": kind, "big": big})
	if dst.hp <= 0.0:
		dst.hp = 0.0
		dst.state = St.KO
		dst.t = 0.0
		over = true
		winner = src.side
		events.append({"type": "ko", "who": dst.side})


## Devuelve true si el aturdimiento entró.
func _stun(x: Fighter, dur: float, from_glyph: bool) -> bool:
	if over or x.state == St.KO:
		return false
	if from_glyph and x.counter_t > 0.0:
		x.counter_t = 0.0
		events.append({"type": "counter", "who": x.side, "kind": "aturdir"})
		_stun(f[1 - x.side], dur, false)
		return false
	if x.shield_t > 0.0:
		events.append({"type": "blocked", "who": x.side, "kind": "aturdir"})
		return false
	if x.state == St.SP_CHARGE or x.state == St.SP_DASH:
		x.special = float(x.cfg["especial_tras_corte"])
		events.append({"type": "interrupt", "who": x.side})
	x.stun_t = maxf(x.stun_t, dur)
	_go(x, St.STUN)
	events.append({"type": "stun", "who": x.side, "t": dur})
	return true


func _go(x: Fighter, s: int) -> void:
	x.state = s
	x.t = 0.0


# --------------------------------------------------------- IA de los Kódex --

func _step_fighter(x: Fighter, o: Fighter, dt: float) -> void:
	x.shield_t = maxf(0.0, x.shield_t - dt)
	x.haste_t = maxf(0.0, x.haste_t - dt)
	x.counter_t = maxf(0.0, x.counter_t - dt)
	x.weak_t = maxf(0.0, x.weak_t - dt)
	x.broken_t = maxf(0.0, x.broken_t - dt)
	if x.state == St.KO:
		return
	x.t += dt
	var h := x.haste()
	var spd := float(x.cfg["velocidad"]) * h
	if x.state != St.STUN:
		x.special = minf(100.0, x.special + float(x.cfg["especial_por_seg"]) * dt)

	match x.state:
		St.STUN:
			x.stun_t -= dt
			if x.stun_t <= 0.0:
				x.stun_t = 0.0
				x.atk_cd = minf(x.atk_cd, 0.5)
				_go(x, St.CIRCLE)

		St.CIRCLE:
			x.wander_t -= dt
			if x.wander_t <= 0.0:
				x.wander_t = rng.randf_range(0.5, 1.1)
				x.wander = Vector2(rng.randf_range(-170.0, 170.0), rng.randf_range(-45.0, 45.0))
			_move_to(x, x.home + x.wander, spd * 0.45, dt)
			x.atk_cd -= dt * h
			if x.atk_cd <= 0.0 and o.state != St.KO:
				x.atk_side = 1.0 if rng.randf() < 0.5 else -1.0
				if o.pos.x < 210.0:
					x.atk_side = 1.0
				elif o.pos.x > ARENA.x - 210.0:
					x.atk_side = -1.0
				if x.special >= 100.0:
					_go(x, St.SP_CHARGE)
					events.append({"type": "sp_charge", "who": x.side,
							"t": float(x.cfg["especial_carga"])})
				else:
					_go(x, St.APPROACH)

		St.APPROACH:
			var tp := _spot(x, o)
			_move_to(x, tp, spd, dt)
			if x.pos.distance_to(tp) <= 14.0 or x.t > 1.6:
				_go(x, St.WINDUP)
				events.append({"type": "windup", "who": x.side})

		St.WINDUP:
			if x.t >= 0.22 / h:
				_strike(x, o)
				if x.state == St.WINDUP:
					_go(x, St.RECOVER)

		St.RECOVER:
			if x.t >= 0.25 / h:
				_go(x, St.RETREAT)

		St.RETREAT:
			_move_to(x, x.home, spd * 0.8, dt)
			if x.pos.distance_to(x.home) < 40.0 or x.t > 0.8:
				x.atk_cd = rng.randf_range(float(x.cfg["ataque_cada_min"]), float(x.cfg["ataque_cada_max"]))
				_go(x, St.CIRCLE)

		St.DODGE:
			x.pos += x.dodge_dir * 520.0 * dt
			_clamp(x)
			if x.t >= 0.28:
				_go(x, St.CIRCLE)

		St.SP_CHARGE:
			if x.t >= float(x.cfg["especial_carga"]):
				x.dash_from = x.pos
				_go(x, St.SP_DASH)
				events.append({"type": "sp_dash", "who": x.side})

		St.SP_DASH:
			var k := clampf(x.t / 0.18, 0.0, 1.0)
			x.pos = x.dash_from.lerp(_spot(x, o), k)
			if k >= 1.0:
				x.special = 0.0
				_go(x, St.RECOVER)
				_deal(x, o, float(x.cfg["especial_dano"]), "special")


func _strike(x: Fighter, o: Fighter) -> void:
	if o.state == St.KO:
		return
	if x.pos.distance_to(o.pos) > ALCANCE * 1.5:
		events.append({"type": "whiff", "who": x.side})
		return
	var can_dodge := o.state in [St.CIRCLE, St.RETREAT, St.APPROACH, St.RECOVER] \
			and o.shield_t <= 0.0 and o.counter_t <= 0.0
	if can_dodge and rng.randf() < float(o.cfg["esquiva_prob"]):
		var away := (o.pos - x.pos).normalized()
		var side_dir := Vector2(-away.y, away.x) * (1.0 if rng.randf() < 0.5 else -1.0)
		o.dodge_dir = (side_dir + away * 0.35).normalized()
		_go(o, St.DODGE)
		events.append({"type": "dodge", "who": o.side})
		return
	var dmg := rng.randf_range(float(x.cfg["dano_min"]), float(x.cfg["dano_max"]))
	var crit := rng.randf() < float(x.cfg["critico_prob"])
	if crit:
		dmg *= float(x.cfg["critico_mult"])
	var before := o.hp
	_deal(x, o, dmg, "basic", crit)
	if o.hp < before:
		x.special = minf(100.0, x.special + float(x.cfg["especial_por_golpe"]))


## Punto donde se planta el atacante: a un lado del rival.
func _spot(x: Fighter, o: Fighter) -> Vector2:
	# Si ya está claramente a un lado, se queda de ese lado (así no se cruzan).
	var dx := x.pos.x - o.pos.x
	var side := x.atk_side if absf(dx) < 30.0 else signf(dx)
	var p := o.pos + Vector2(side * LADO, 0.0)
	if p.x < 50.0 or p.x > ARENA.x - 50.0:
		p = o.pos + Vector2(-side * LADO, 0.0)
	p.x = clampf(p.x, 50.0, ARENA.x - 50.0)
	return p


func _move_to(x: Fighter, target: Vector2, speed: float, dt: float, stop_dist := 4.0) -> void:
	var d := target - x.pos
	var dist := d.length()
	if dist <= stop_dist:
		return
	x.pos += d / dist * minf(speed * dt, dist - stop_dist)
	_clamp(x)


func _clamp(x: Fighter) -> void:
	x.pos.x = clampf(x.pos.x, 50.0, ARENA.x - 50.0)
	x.pos.y = clampf(x.pos.y, 40.0, ARENA.y - 40.0)
