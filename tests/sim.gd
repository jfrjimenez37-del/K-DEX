extends SceneTree
## Simula muchas peleas sin pantalla para medir el balance.
## Uso:  godot --headless --path . --script tests/sim.gd -- 400
## Qué debe salir: "nada" casi siempre pierde, "aleatorio" queda parejo,
## "listo" casi siempre gana, y las peleas duran entre 60 y 120 segundos.

const DT := 1.0 / 60.0


func _init() -> void:
	var n := 300
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		n = int(args[0])
	var ok := true
	for mode in ["nada", "aleatorio", "listo"]:
		var wins := 0
		var durs: Array[float] = []
		var timeouts := 0
		var casts := 0
		for i in n:
			var c := Combat.new(1000 + i)
			var b := Bot.new(mode, 5000 + i)
			while not c.over:
				b.step(c, DT)
				c.step(DT)
				for e in c.events:
					if e["type"] == "timeout":
						timeouts += 1
				c.events.clear()
			if c.winner == 0:
				wins += 1
			casts += int(c.stats["glifos"])
			durs.append(c.time)
		durs.sort()
		var sum := 0.0
		for d in durs:
			sum += d
		var in_range := 0
		for d in durs:
			if d >= 60.0 and d <= 120.0:
				in_range += 1
		print("%-10s gana %5.1f%%  | dura media %5.1fs  p5 %5.1f  p50 %5.1f  p95 %5.1f  max %5.1f | 60-120s: %4.1f%% | fin por tiempo %d | glifos/pelea %.1f" % [
			mode, 100.0 * wins / n, sum / n, durs[int(n * 0.05)], durs[int(n * 0.5)],
			durs[int(n * 0.95)], durs[n - 1], 100.0 * in_range / n, timeouts, float(casts) / n])
	quit(0 if ok else 1)
