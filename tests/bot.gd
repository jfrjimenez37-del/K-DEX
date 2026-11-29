class_name Bot
extends RefCounted
## Jugadores automáticos para medir el balance sin pantalla.
##   "nada"      -> nunca lanza Glifos
##   "aleatorio" -> lanza cualquier Glifo que pueda pagar, sin pensar
##   "listo"     -> reacciona a los avisos y guarda el Remate para el momento justo

var mode := "listo"
var rng := RandomNumberGenerator.new()
var wait := 0.0          # tiempo de reacción humano


func _init(m: String, seed_value: int) -> void:
	mode = m
	rng.seed = seed_value


func _find(c: Combat, id: String) -> int:
	for i in c.hand.size():
		if c.hand[i] == id and c.can_play(i):
			return i
	return -1


func _has(c: Combat, id: String) -> bool:
	return c.hand.has(id)


func step(c: Combat, dt: float) -> void:
	if c.over or mode == "nada":
		return
	wait -= dt
	if wait > 0.0:
		return
	var i := -1
	if mode == "aleatorio":
		var opts: Array[int] = []
		for k in c.hand.size():
			if c.can_play(k):
				opts.append(k)
		if not opts.is_empty():
			i = opts[rng.randi_range(0, opts.size() - 1)]
			wait = rng.randf_range(0.4, 1.5)
	else:
		i = _smart(c)
		if i >= 0:
			wait = 0.35
	if i >= 0:
		c.play_card(i)


func _smart(c: Combat) -> int:
	var me := c.f[0]
	var foe := c.f[1]
	var threat := foe.state == Combat.St.SP_CHARGE or c.rival_pending in ["rayo", "remate", "aturdir"]
	var protected := me.shield_t > 0.3 or me.counter_t > 0.3
	# 1) Reaccionar a un aviso.
	if threat and not protected:
		var k := _find(c, "contraataque")
		if k < 0:
			k = _find(c, "escudo")
		if k < 0 and foe.state == Combat.St.SP_CHARGE:
			k = _find(c, "aturdir")
		if k >= 0:
			return k
	var foe_open := foe.shield_t <= 0.0
	# 2) Remate cuando duele doble.
	var weak := foe.stun_t > 0.25 or foe.frac() < float(Balance.GLIFOS["remate"]["vida_debil"])
	if weak and foe_open:
		var k2 := _find(c, "remate")
		if k2 >= 0:
			return k2
	# 3) Preparar el combo Aturdir -> Remate.
	if _has(c, "aturdir") and _has(c, "remate") and foe_open:
		if c.energy >= 9.9:
			return _find(c, "aturdir")
		return -1 if c.energy < 9.9 and not threat and me.frac() > 0.35 else _fallback(c, me, foe, foe_open)
	return _fallback(c, me, foe, foe_open)


func _fallback(c: Combat, me: Combat.Fighter, foe: Combat.Fighter, foe_open: bool) -> int:
	if me.frac() < 0.8:
		var k := _find(c, "curar")
		if k >= 0:
			return k
	var reserve := 2.0   # guarda algo para defenderse
	if foe_open and (c.energy >= 3.0 + reserve or foe.hp <= float(Balance.GLIFOS["rayo"]["dano"])):
		var k2 := _find(c, "rayo")
		if k2 >= 0:
			return k2
	if c.energy >= 2.0 + reserve + 1.0:
		var k3 := _find(c, "acelerar")
		if k3 >= 0:
			return k3
	if c.energy >= 9.9:
		# Mano atascada: suelta algo para que el mazo avance.
		for id in ["aturdir", "escudo", "contraataque", "curar", "rayo", "acelerar", "remate"]:
			if id == "remate" and not foe_open:
				continue
			var k4 := _find(c, id)
			if k4 >= 0:
				return k4
	return -1
