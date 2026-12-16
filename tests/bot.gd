class_name Bot
extends RefCounted
## Jugadores automáticos para medir el balance sin pantalla.
##   "nada"      -> nunca lanza Glifos
##   "aleatorio" -> lanza cualquier Glifo que pueda pagar, sin pensar
##   "listo"     -> reacciona a los avisos y guarda el Remate para el momento justo
## El bot "listo" sabe usar los 12 Glifos, así que sirve para probar cualquier mazo.

var mode := "listo"
var rng := RandomNumberGenerator.new()
var wait := 0.0          # pausa entre un Glifo y el siguiente
var threat_on := false   # había un aviso el cuadro anterior
var react := 0.0         # lo que tarda en reaccionar a un aviso nuevo (como una persona)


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
	var i := decide(c, dt)
	if i >= 0:
		c.play_card(i)


## Devuelve qué carta de la mano tocaría ahora (-1 = ninguna).
func decide(c: Combat, dt: float) -> int:
	if c.over or mode == "nada":
		return -1
	wait -= dt
	# Un aviso nuevo (Glifo rival o Especial) no se ve al instante.
	var now := c.rival_pending != "" or c.f[1].state == Combat.St.SP_CHARGE
	if now and not threat_on:
		react = rng.randf_range(0.3, 0.7)
	threat_on = now
	react -= dt
	if wait > 0.0:
		return -1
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
	return i


func _smart(c: Combat) -> int:
	var me := c.f[0]
	var foe := c.f[1]
	var seen := react <= 0.0     # ya le dio tiempo a ver el aviso
	var threat := seen and (foe.state == Combat.St.SP_CHARGE or c.rival_pending in ["rayo", "remate", "aturdir"])
	var protected := me.shield_t > 0.3 or me.counter_t > 0.3
	# 1) Reaccionar a un aviso.
	if threat and not protected:
		var k := _find(c, "contraataque")
		if k < 0:
			k = _find(c, "escudo")
		if k < 0 and foe.state == Combat.St.SP_CHARGE:
			k = _find(c, "aturdir")
		if k < 0 and foe.weak_t <= 0.0 and (foe.state == Combat.St.SP_CHARGE or c.rival_pending in ["rayo", "remate"]):
			k = _find(c, "debilitar")
		if k >= 0:
			return k
	# 1b) Quebrar cuando el rival se protege o va a curarse.
	if foe.broken_t <= 0.3 and (foe.shield_t > 0.5 or (seen and c.rival_pending in ["escudo", "curar"])):
		var kq := _find(c, "quebrar")
		if kq >= 0:
			return kq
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
	if c.channel_t <= 0.0:
		var kc := _find(c, "canalizar")
		if kc >= 0:
			return kc
	if foe_open and me.frac() < 0.92 and c.energy >= 4.0 + reserve:
		var kd := _find(c, "drenar")
		if kd >= 0:
			return kd
	if me.special < 60.0 and me.state == Combat.St.CIRCLE and c.energy >= 3.0 + reserve:
		var ks := _find(c, "sobrecarga")
		if ks >= 0:
			return ks
	if foe_open and (c.energy >= 3.0 + reserve or foe.hp <= float(Balance.GLIFOS["rayo"]["dano"])):
		var k2 := _find(c, "rayo")
		if k2 >= 0:
			return k2
	if c.energy >= 2.0 + reserve + 1.0:
		var k3 := _find(c, "acelerar")
		if k3 >= 0:
			return k3
	if foe.weak_t <= 0.0 and c.energy >= 3.0 + reserve + 2.0:
		var kw := _find(c, "debilitar")
		if kw >= 0:
			return kw
	if c.energy >= 9.9:
		# Mano atascada: suelta algo para que el mazo avance.
		for id in ["aturdir", "debilitar", "drenar", "sobrecarga", "escudo", "contraataque", "curar", "rayo", "acelerar",
				"quebrar", "canalizar", "remate"]:
			if id in ["remate", "drenar"] and not foe_open:
				continue
			var k4 := _find(c, id)
			if k4 >= 0:
				return k4
	return -1
