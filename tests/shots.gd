extends SceneTree
## Recorre el juego entero con toques reales y guarda capturas (correr con Xvfb):
##   xvfb-run -a godot --path . --script tests/shots.gd -- <carpeta> [ancho alto] [bot] [rival] [dificultad] [mazo]
## Portada -> Preparar pelea -> Tu mazo -> pelea completa -> resultado -> Cambiar -> otra pelea.
## `mazo` es una lista separada por comas, por ejemplo: rayo,rayo,drenar,quebrar,...

var main: Node
var out_dir := "user://shots"
var frame := 0
var bot: Bot
var shots_left := {}
var end_frame := -1
var n := 0
var rival := "pantorma"
var dificultad := "facil"
var mazo: Array = []
var fights := 0
var solo_menus := false      # con "menus" al final: prueba solo las pantallas de antes de la pelea


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	if args.size() > 2:
		DisplayServer.window_set_size(Vector2i(int(args[1]), int(args[2])))
	solo_menus = "menus" in args
	bot = Bot.new(args[3] if args.size() > 3 else "listo", 42)
	if args.size() > 4:
		rival = args[4]
	if args.size() > 5:
		dificultad = args[5]
	mazo = Balance.MAZO_INICIAL.duplicate()
	if args.size() > 6 and args[6] != "menus":
		mazo = Array(args[6].split(","))
	Engine.max_fps = 60
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_root().get_node("Sfx").enabled = false
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)


func shot(name: String) -> void:
	n += 1
	var img := get_root().get_texture().get_image()
	img.save_png("%s/%02d_%s.png" % [out_dir, n, name])
	print("shot ", name, " t=", "%.1f" % main.combat.time)


func _process(dt: float) -> bool:
	if main == null:
		return false
	frame += 1
	var prep = main.prep
	if frame == 30:
		shot("titulo")
		main.tap(Vector2(360, 640))
	if frame == 50:
		# Lo que se va a jugar (no depende de lo guardado en esta máquina)
		prep.rival = "pantorma"
		prep.dificultad = "facil"
		prep.mazo = Balance.MAZO_INICIAL.duplicate()
	if frame == 60:
		shot("preparar")
		main.tap(prep.deck_rect.get_center())
	if frame == 85:
		# Quita dos cartas y toca Glifos nuevos: se ve el editor a medio armar
		main.tap(prep.slot_rects[0].get_center())
		main.tap(prep.slot_rects[0].get_center())
		main.tap(prep.cell_rects[Balance.GLIFOS_ORDEN.find("quebrar")].get_center())
	if frame == 95:
		shot("mazo_falta_una")
		main.tap(prep.done_rect.get_center())      # no debe dejar salir
		assert(prep.modo == "mazo", "No se debe salir del editor con el mazo incompleto")
		main.tap(prep.cell_rects[Balance.GLIFOS_ORDEN.find("drenar")].get_center())
		main.tap(prep.cell_rects[Balance.GLIFOS_ORDEN.find("remate")].get_center())   # lleno y repetido: no entra
	if frame == 105:
		shot("mazo_lleno")
		assert(prep.mazo.size() == 8, "El mazo no pasa de 8 cartas")
		main.tap(prep.done_rect.get_center())
		assert(prep.modo == "prep", "Con 8 cartas se sale del editor")
		# Un doble toque en LISTO no debe empezar la pelea (¡PELEAR! queda justo debajo)
		main.tap(prep.fight_rect.get_center())
		if main.phase != main.Phase.PREP:
			print("FALLA: el doble toque en LISTO empezó la pelea")
			quit(1)
	if frame == 110 and solo_menus:
		print("OK menus")
		quit(0)
	if frame == 130:
		prep.mazo = mazo.duplicate()
		main.tap(prep.rival_rects[Balance.RIVALES_ORDEN.find(rival)].get_center())
		main.tap(prep.dif_rects[Balance.DIFICULTAD_ORDEN.find(dificultad)].get_center())
	if frame == 140:
		shot("preparar_elegido")
		main.tap(prep.fight_rect.get_center())
		assert(main.phase == main.Phase.INTRO, "¡PELEAR! empieza la pelea")
	if frame == 185:
		shot("pelea_intro")
	var c: Combat = main.combat
	if main.phase == main.Phase.FIGHT:
		# El bot decide; se lanza por el mismo camino que un toque real.
		var hand := c.hand.duplicate()
		var i: int = bot.decide(c, dt)
		if i >= 0:
			main.tap(main.card_rects[i].get_center())
			if not shots_left.has("glifo_" + hand[i]):
				shots_left["glifo_" + hand[i]] = frame + 4
		if c.rival_pending != "" and not shots_left.has("aviso"):
			shots_left["aviso"] = frame + 6
		for k2 in 2:
			if c.f[k2].state == Combat.St.WINDUP and not shots_left.has("golpe_%d" % k2) and c.time > 3.0:
				shots_left["golpe_%d" % k2] = frame + 16
		if c.f[1].state == Combat.St.SP_CHARGE and not shots_left.has("especial_rival"):
			shots_left["especial_rival"] = frame + 30
		if c.f[1].broken_t > 0.0 and not shots_left.has("rival_quebrado"):
			shots_left["rival_quebrado"] = frame + 20
		if c.f[0].broken_t > 0.0 and not shots_left.has("tu_quebrado"):
			shots_left["tu_quebrado"] = frame + 20
		if c.furia and not shots_left.has("furia"):
			shots_left["furia"] = frame + 30
		if frame % 600 == 0:
			shot("pelea_%ds" % int(c.time))
	for k in shots_left.keys():
		if shots_left[k] == frame:
			shot(k)
	if main.phase == main.Phase.END and end_frame < 0:
		end_frame = frame
		fights += 1
	if end_frame > 0 and frame == end_frame + 70:
		shot("final")
		print("fin: gana ", "jugador" if c.winner == 0 else "rival", " en ", "%.0f" % c.time, " s")
		main.tap(main.change_rect.get_center())
		assert(main.phase == main.Phase.PREP, "CAMBIAR vuelve a Preparar pelea")
	if end_frame > 0 and frame == end_frame + 100:
		main.tap(prep.fight_rect.get_center())
		assert(main.phase == main.Phase.INTRO, "Se puede volver a pelear")
	if end_frame > 0 and frame == end_frame + 200:
		shot("otra_pelea")
		assert(main.phase == main.Phase.FIGHT and main.combat.time < 8.0, "La segunda pelea empieza de cero")
		print("OK")
		quit(0)
	if frame > 60 * 220:
		print("TIMEOUT")
		quit(1)
	return false
