extends SceneTree
## Pruebas de las reglas del juego, sin pantalla.
## Uso:  godot --headless --path . --script tests/reglas.gd
## Si todo va bien termina con "0 fallas".

const DT := 1.0 / 60.0

var fails := 0
var n := 0


func ok(cond: bool, msg: String) -> void:
	n += 1
	if not cond:
		fails += 1
		print("FALLA: ", msg)


func near(a: float, b: float, msg: String, eps := 0.01) -> void:
	ok(absf(a - b) <= eps, "%s (salió %s, se esperaba %s)" % [msg, a, b])


func _init() -> void:
	_glifos_nuevos()
	_rivales_y_dificultad()
	_mazo_en_la_pelea()
	_ajustes()
	print("%d pruebas, %d fallas" % [n, fails])
	quit(1 if fails > 0 else 0)


func _has_event(c: Combat, type: String) -> bool:
	for e in c.events:
		if e["type"] == type:
			return true
	return false


func _glifos_nuevos() -> void:
	var g: Dictionary = Balance.GLIFOS
	var vida_rival := float(Balance.RIVALES["pantorma"]["kodex"]["vida"])

	# Drenar: quita vida al rival y cura lo mismo.
	var c := Combat.new(7)
	c.f[0].hp = 500.0
	c._apply_glyph(0, "drenar", g["drenar"])
	var dd := float(g["drenar"]["dano"])
	near(c.f[1].hp, vida_rival - dd, "Drenar quita su daño")
	near(c.f[0].hp, 500.0 + dd * float(g["drenar"]["cura_mult"]), "Drenar cura lo que quita")
	# Drenar contra Escudo: ni daño ni cura.
	c = Combat.new(7)
	c.f[0].hp = 500.0
	c.f[1].shield_t = 2.0
	c._apply_glyph(0, "drenar", g["drenar"])
	near(c.f[1].hp, vida_rival, "Drenar no atraviesa el Escudo")
	near(c.f[0].hp, 500.0, "Drenar bloqueado no cura")
	# Drenar no cura por encima de la vida máxima.
	c = Combat.new(7)
	c._apply_glyph(0, "drenar", g["drenar"])
	near(c.f[0].hp, c.f[0].hp_max, "Drenar no pasa de la vida máxima")

	# Sobrecarga: sube la barra de Especial.
	c = Combat.new(7)
	c.f[0].special = 10.0
	c._apply_glyph(0, "sobrecarga", g["sobrecarga"])
	near(c.f[0].special, minf(100.0, 10.0 + float(g["sobrecarga"]["especial"])), "Sobrecarga llena el Especial")

	# Debilitar: el rival hace menos daño durante un tiempo.
	c = Combat.new(7)
	c._apply_glyph(0, "debilitar", g["debilitar"])
	near(c.f[1].weak_t, float(g["debilitar"]["duracion"]), "Debilitar dura lo que dice balance")
	var hp0 := c.f[0].hp
	c._deal(c.f[1], c.f[0], 100.0, "basic")
	near(hp0 - c.f[0].hp, 100.0 * float(g["debilitar"]["mult"]), "Rival debilitado pega menos")
	c.step(0.5)
	ok(c.f[1].weak_t < float(g["debilitar"]["duracion"]), "Debilitar se va gastando")

	# Quebrar: quita Escudo y Acelerar, y bloquea Escudo y Curar un tiempo.
	c = Combat.new(7)
	c.f[1].shield_t = 3.0
	c.f[1].haste_t = 3.0
	c._apply_glyph(0, "quebrar", g["quebrar"])
	near(c.f[1].shield_t, 0.0, "Quebrar quita el Escudo")
	near(c.f[1].haste_t, 0.0, "Quebrar quita el Acelerar")
	near(c.f[1].broken_t, float(g["quebrar"]["duracion"]), "Quebrar dura lo que dice balance")
	var rg: Dictionary = c.rcfg["glifos"]
	c.events.clear()
	c._apply_glyph(1, "escudo", rg["escudo"])
	near(c.f[1].shield_t, 0.0, "Rival quebrado no puede usar Escudo")
	ok(_has_event(c, "fizzle"), "El Glifo perdido avisa con un evento")
	c.f[1].hp = 400.0
	c._apply_glyph(1, "curar", rg["curar"])
	near(c.f[1].hp, 400.0, "Rival quebrado no puede curarse")
	c.f[1].broken_t = 0.0
	c._apply_glyph(1, "escudo", rg["escudo"])
	ok(c.f[1].shield_t > 0.0, "Al pasar el efecto, el Escudo vuelve a funcionar")

	# Si el rival te quiebra a ti: pierdes tu Escudo y no puedes lanzar protección.
	c = Combat.new(7, {"rival": "rival2", "mazo": ["escudo", "curar", "contraataque", "rayo", "drenar", "debilitar", "aturdir", "remate"]})
	c.f[0].shield_t = 3.0
	c.energy = 10.0
	c._apply_glyph(1, "quebrar", c.rcfg["glifos"]["quebrar"])
	near(c.f[0].shield_t, 0.0, "El Quebrar rival te quita el Escudo")
	near(c.f[0].broken_t, float(c.rcfg["glifos"]["quebrar"]["duracion"]), "El Quebrar rival dura lo que dice balance")
	for i in c.hand.size():
		ok(c.can_play(i) == (not c.hand[i] in Combat.PROTECCION), "Quebrado: %s %s" % [c.hand[i], "no se puede lanzar" if c.hand[i] in Combat.PROTECCION else "sí se puede lanzar"])
	c.f[0].broken_t = 0.0
	ok(c.can_play(0) and c.can_play(1) and c.can_play(2), "Al pasar el efecto se puede lanzar todo")

	# Canalizar: la energía se recarga más rápido y no se acumula.
	c = Combat.new(7)
	c._apply_glyph(0, "canalizar", g["canalizar"])
	c._apply_glyph(0, "canalizar", g["canalizar"])
	near(c.channel_mult, float(g["canalizar"]["mult"]), "Canalizar dos veces no se multiplica")
	c.energy = 0.0
	for i in 60:
		c.step(DT)
	near(c.energy, float(Balance.ENERGIA["recarga_por_seg"]) * float(g["canalizar"]["mult"]), "Canalizar acelera la recarga", 0.03)


func _run(c: Combat, bot_seed: int) -> void:
	var b := Bot.new("aleatorio", bot_seed)
	while not c.over:
		b.step(c, DT)
		c.step(DT)
		c.events.clear()


func _rivales_y_dificultad() -> void:
	# Fácil + Pantorma + mazo inicial es exactamente la pelea de siempre.
	for s in [11, 12, 13]:
		var a := Combat.new(s)
		var b := Combat.new(s, {"rival": "pantorma", "dificultad": "facil", "mazo": Balance.MAZO_INICIAL})
		_run(a, s)
		_run(b, s)
		ok(a.winner == b.winner and is_equal_approx(a.time, b.time), "Fácil+Pantorma = pelea por defecto (semilla %d)" % s)
	near(float(Balance.DIFICULTAD["facil"]["dano"]), 1.0, "Fácil no cambia el daño")
	near(float(Balance.DIFICULTAD["facil"]["espera"]), 1.0, "Fácil no cambia la espera")
	near(float(Balance.DIFICULTAD["facil"]["aviso"]), 1.0, "Fácil no cambia el aviso")

	# Rival elegido.
	var c := Combat.new(7, {"rival": "rival2"})
	var k2: Dictionary = Balance.RIVALES["rival2"]["kodex"]
	near(c.f[1].hp_max, float(k2["vida"]), "El rival 2 entra con su vida")
	ok(c.f[1].cfg["nombre"] == k2["nombre"], "El rival 2 entra con su nombre")
	# Rival o nivel que no existen: no falla, usa los primeros.
	c = Combat.new(7, {"rival": "nadie", "dificultad": "imposible"})
	ok(c.rival_id == Balance.RIVALES_ORDEN[0] and c.dif_id == Balance.DIFICULTAD_ORDEN[0], "Rival o nivel desconocido usa el primero")

	# Difícil: el rival pega más y avisa menos.
	var dif: Dictionary = Balance.DIFICULTAD["dificil"]
	ok(float(dif["dano"]) > 1.0 and float(dif["aviso"]) < 1.0 and float(dif["espera"]) < 1.0, "Difícil es más duro que Fácil")
	c = Combat.new(7, {"dificultad": "dificil"})
	var hp0 := c.f[0].hp
	c._deal(c.f[1], c.f[0], 100.0, "basic")
	near(hp0 - c.f[0].hp, 100.0 * float(dif["dano"]), "En Difícil el rival pega más")
	var hp1 := c.f[1].hp
	c._deal(c.f[0], c.f[1], 100.0, "basic")
	near(hp1 - c.f[1].hp, 100.0, "En Difícil Voltrion pega igual")
	c.rival_cd = 0.0
	c.step(DT)
	ok(c.rival_pending != "", "El Cruzante rival prepara un Glifo")
	var base := float(c.rcfg["aviso_remate"]) if c.rival_pending == "remate" else float(c.rcfg["aviso"])
	near(c.rival_pending_total, base * float(dif["aviso"]), "En Difícil el aviso dura menos")


func _mazo_en_la_pelea() -> void:
	var mazo := ["drenar", "drenar", "quebrar", "canalizar", "sobrecarga", "debilitar", "aturdir", "remate"]
	for s in 40:
		var c := Combat.new(s, {"mazo": mazo})
		ok(not c.hand.has("remate"), "El Remate nunca sale en la primera mano (semilla %d)" % s)
		var all: Array = c.hand.duplicate()
		all.append_array(c.queue)
		all.sort()
		var want := mazo.duplicate()
		want.sort()
		ok(all == want, "La mano y el mazo son las 8 cartas elegidas (semilla %d)" % s)
	# Mazo imposible (vacío o con Glifos que no existen): se usa el inicial.
	var c2 := Combat.new(3, {"mazo": ["inventado"]})
	ok(c2.hand.size() == Balance.MANO and c2.queue.size() == Balance.MAZO_INICIAL.size() - Balance.MANO, "Mazo inválido usa el inicial")


func _ajustes() -> void:
	var ini: Array = Balance.MAZO_INICIAL
	ok(Ajustes.mazo_valido(ini), "El mazo inicial es válido")
	ok(not Ajustes.mazo_valido(["rayo", "rayo", "rayo", "escudo", "curar", "acelerar", "aturdir", "remate"]), "Tres copias no vale")
	ok(not Ajustes.mazo_valido(["remate", "remate", "rayo", "escudo", "curar", "acelerar", "aturdir", "drenar"]), "Dos Remates no vale")
	ok(not Ajustes.mazo_valido(ini.slice(0, 7)), "Siete cartas no vale")
	ok(not Ajustes.mazo_valido(["rayo", "rayo", "escudo", "curar", "acelerar", "aturdir", "remate", "inventado"]), "Un Glifo que no existe no vale")
	ok(not Ajustes.mazo_valido(null) and not Ajustes.mazo_valido("rayo") and not Ajustes.mazo_valido([1, 2, 3, 4, 5, 6, 7, 8]), "Cosas que no son un mazo no valen")
	ok(Ajustes.copias_max("remate") == 1 and Ajustes.copias_max("rayo") == int(Balance.MAZO_REGLAS["copias_max"]), "Copias máximas")
	ok(Ajustes.puede_anadir(["rayo"], "rayo") and not Ajustes.puede_anadir(["rayo", "rayo"], "rayo"), "Se puede añadir hasta el máximo de copias")
	ok(not Ajustes.puede_anadir(["remate"], "remate"), "No se puede añadir un segundo Remate")
	for u in Balance.MAZO_REGLAS["unicos"]:
		ok(Ajustes.copias_max(u) == 1 and not Ajustes.puede_anadir([u], u), "Solo una copia de " + u)
	ok(not Ajustes.puede_anadir(ini, "drenar"), "No se puede añadir a un mazo lleno")
	ok(not Ajustes.puede_anadir([], "inventado"), "No se puede añadir un Glifo que no existe")

	var def := Ajustes.por_defecto()
	ok(def["mazo"] == ini and def["rival"] == Balance.RIVALES_ORDEN[0] and def["dificultad"] == Balance.DIFICULTAD_ORDEN[0], "Valores por defecto")
	for bad in [null, "x", 3, [], {}, {"mazo": ["rayo", "inventado"]}, {"mazo": 5, "rival": 7, "dificultad": []},
			{"rival": "nadie", "dificultad": "imposible"}]:
		ok(Ajustes.limpiar(bad) == def, "Ajustes dañados vuelven a los de por defecto: %s" % str(bad))
	var mine := {"mazo": ["drenar", "drenar", "quebrar", "canalizar", "sobrecarga", "debilitar", "aturdir", "remate"],
			"rival": "rival2", "dificultad": "dificil"}
	ok(Ajustes.limpiar(mine) == mine, "Ajustes buenos se respetan")
	# Lo bueno se respeta aunque otra parte esté dañada.
	var mix := Ajustes.limpiar({"mazo": "roto", "rival": "rival2", "dificultad": "normal"})
	ok(mix["mazo"] == ini and mix["rival"] == "rival2" and mix["dificultad"] == "normal", "Solo se repone la parte dañada")

	var ruta := "user://prueba_ajustes.json"
	Ajustes.guardar(mine, ruta)
	ok(Ajustes.cargar(ruta) == mine, "Guardar y cargar devuelve lo mismo")
	for basura in ["", "esto no es json {{{", "[1,2,3]", "null"]:
		var fa := FileAccess.open(ruta, FileAccess.WRITE)
		fa.store_string(basura)
		fa.close()
		ok(Ajustes.cargar(ruta) == def, "Archivo con basura vuelve a los de por defecto: '%s'" % basura)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	ok(Ajustes.cargar(ruta) == def, "Sin archivo guardado se usan los de por defecto")
