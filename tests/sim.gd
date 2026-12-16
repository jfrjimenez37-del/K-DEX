extends SceneTree
## Simula muchas peleas sin pantalla para medir el balance.
## Uso:  godot --headless --path . --script tests/sim.gd -- 200
##       (el número es cuántas peleas por fila; añade "base" para medir solo la pelea original)
##
## Parte 1: cada rival en cada dificultad, con el mazo inicial y tres formas de jugar:
##   "nada" (sin Glifos), "aleatorio" (Glifos sin pensar) y "listo" (jugando bien).
## Parte 2: varios mazos de ejemplo, jugando bien, contra cada rival en cada dificultad.
## Qué debe salir: "nada" pierde siempre; "listo" gana cerca de 95 / 70 / 40 %
## en Fácil / Normal / Difícil; las peleas duran entre 60 y 120 segundos; y ningún
## mazo gana casi siempre en Difícil contra los dos rivales.

const DT := 1.0 / 60.0

const MAZOS := {
	"inicial": [],
	"muralla": ["escudo", "contraataque", "curar", "curar", "debilitar", "debilitar", "drenar", "remate"],
	"asalto": ["rayo", "rayo", "drenar", "sobrecarga", "canalizar", "aturdir", "escudo", "remate"],
	"mixto": ["rayo", "drenar", "sobrecarga", "canalizar", "escudo", "contraataque", "aturdir", "remate"],
	"rompedor": ["quebrar", "quebrar", "aturdir", "debilitar", "drenar", "escudo", "contraataque", "remate"],
	"sin_escudo": ["debilitar", "debilitar", "drenar", "drenar", "curar", "curar", "aturdir", "remate"],
}


func _run(n: int, mode: String, setup: Dictionary) -> Dictionary:
	var wins := 0
	var sum := 0.0
	var timeouts := 0
	var in_range := 0
	for i in n:
		var c := Combat.new(1000 + i, setup)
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
		sum += c.time
		if c.time >= 60.0 and c.time <= 120.0:
			in_range += 1
	return {"gana": 100.0 * wins / n, "dura": sum / n, "rango": 100.0 * in_range / n, "tiempo": timeouts}


func _init() -> void:
	var n := 300
	var solo_base := false
	for a in OS.get_cmdline_user_args():
		if a == "base":
			solo_base = true
		elif a.is_valid_int():
			n = int(a)
	print("== Parte 1: mazo inicial (%d peleas por fila) ==" % n)
	for rival in Balance.RIVALES_ORDEN:
		for dif in Balance.DIFICULTAD_ORDEN:
			for mode in ["nada", "aleatorio", "listo"]:
				var r := _run(n, mode, {"rival": rival, "dificultad": dif})
				print("%-9s %-8s %-10s gana %5.1f%% | dura %5.1f s | 60-120 s: %5.1f%% | fin por tiempo %d" % [
					rival, dif, mode, r["gana"], r["dura"], r["rango"], r["tiempo"]])
			if solo_base:
				quit(0)
				return
	print("== Parte 2: mazos de ejemplo, jugando bien ==")
	for name in MAZOS:
		var line := "%-8s" % name
		for rival in Balance.RIVALES_ORDEN:
			for dif in Balance.DIFICULTAD_ORDEN:
				var setup := {"rival": rival, "dificultad": dif}
				if not MAZOS[name].is_empty():
					assert(Ajustes.mazo_valido(MAZOS[name]), "Mazo de ejemplo no válido: " + name)
					setup["mazo"] = MAZOS[name]
				var r := _run(n, "listo", setup)
				line += " | %s/%s %3.0f%% %3.0fs" % [rival.substr(0, 4), dif.substr(0, 3), r["gana"], r["dura"]]
		print(line)
	quit(0)
