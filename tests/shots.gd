extends SceneTree
## Juega una pelea completa con el bot y guarda capturas (correr con Xvfb):
##   xvfb-run -a godot --path . --script tests/shots.gd -- <carpeta> [ancho alto] [bot]

var main: Node
var out_dir := "user://shots"
var frame := 0
var bot: Bot
var shots_left := {}
var end_frame := -1
var n := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	if args.size() > 2:
		DisplayServer.window_set_size(Vector2i(int(args[1]), int(args[2])))
	bot = Bot.new(args[3] if args.size() > 3 else "listo", 42)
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
	if frame == 30:
		shot("titulo")
		main.tap(Vector2(360, 640))
	if frame == 60:
		shot("pelea_intro")
	var c: Combat = main.combat
	if main.phase == main.Phase.FIGHT:
		# El bot decide; se lanza por el mismo camino que un toque real.
		var hand := c.hand.duplicate()
		bot.wait -= dt
		if bot.wait <= 0.0:
			var i := bot._smart(c) if bot.mode == "listo" else -1
			if i >= 0:
				main.tap(main.card_rects[i].get_center())
				bot.wait = 0.35
				if not shots_left.has("glifo_" + hand[i]):
					shots_left["glifo_" + hand[i]] = frame + 4
		if c.rival_pending in ["rayo", "remate", "aturdir"] and not shots_left.has("aviso"):
			shots_left["aviso"] = frame + 6
		if not shots_left.has("pista") and c.rival_pending in ["rayo", "remate", "aturdir"] and (c.hand.has("escudo") or c.hand.has("contraataque")):
			shots_left["pista"] = frame + 1
		for k2 in 2:
			if c.f[k2].state == Combat.St.WINDUP and not shots_left.has("golpe_%d" % k2) and c.time > 3.0:
				shots_left["golpe_%d" % k2] = frame + 16
		if c.f[1].state == Combat.St.SP_CHARGE and not shots_left.has("especial_rival"):
			shots_left["especial_rival"] = frame + 30
		if c.f[0].state == Combat.St.SP_CHARGE and not shots_left.has("especial_voltrion"):
			shots_left["especial_voltrion"] = frame + 40
		if c.furia and not shots_left.has("furia"):
			shots_left["furia"] = frame + 30
		if frame % 600 == 0:
			shot("pelea_%ds" % int(c.time))
	for k in shots_left.keys():
		if shots_left[k] == frame:
			shot(k)
	if main.phase == main.Phase.KO and not shots_left.has("ko"):
		shots_left["ko"] = frame + 12
	if main.phase == main.Phase.END and end_frame < 0:
		end_frame = frame
	if end_frame > 0 and frame == end_frame + 70:
		shot("final")
		main.tap(main.again_rect.get_center())
	if end_frame > 0 and frame == end_frame + 200:
		shot("otra_vez")
		print("fin: gana ", "jugador" if c.winner == 0 else "rival")
		quit(0)
	if frame > 60 * 200:
		print("TIMEOUT")
		quit(1)
	return false
