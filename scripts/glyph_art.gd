class_name GlyphArt
extends RefCounted
## Dibujo de los Glifos, siguiendo el anillo de Glifos del anime
## (docs/referencias/eyecatch_anillo_glifos.jpg): runas de trazo grueso con
## puntas redondeadas y brillo de neón, dentro de un doble anillo con runas
## pequeñas.
##
## Colores del anime: los Glifos normales brillan en cian/turquesa. El dorado
## se reserva para Voltrion y su vínculo con el Cruzante: por eso el Remate,
## el Glifo que decide la pelea, es el único dorado.

const TURQUESA := Color("3df5d0")     # color base de la energía de los Glifos
const DORADO := Color("ffc93c")

const COLOR := {
	"rayo": Color("7ff3ff"),
	"escudo": Color("46e3f0"),
	"curar": Color("4dffb4"),
	"acelerar": Color("3df5d0"),
	"aturdir": Color("58cdf8"),
	"contraataque": Color("38e8e0"),
	"drenar": Color("52f2c0"),
	"sobrecarga": Color("8ff0ff"),
	"debilitar": Color("4fd6e8"),
	"quebrar": Color("62e0ff"),
	"canalizar": Color("4cc4ff"),
	"remate": Color("ffc93c"),
}

## Cada runa es una lista de trazos; cada trazo es una lista de puntos x,y
## en una cuadrícula de -1 a 1 (y hacia abajo).
const RUNAS := {
	# Rayo: un relámpago en zigzag y una chispa
	"rayo": [[0.30, -1.0, -0.45, 0.05, 0.40, -0.10, -0.30, 1.0], [0.72, 0.62, 0.72, 0.64]],
	# Escudo: una barrera abierta por arriba con un sello dentro
	"escudo": [[-0.25, -0.85, -0.75, -0.85, -0.75, 0.25, 0.0, 0.95, 0.75, 0.25, 0.75, -0.85, 0.25, -0.85],
			[0.0, -0.40, 0.0, 0.30]],
	# Curar: una cruz de vida sostenida por un cuenco
	"curar": [[0.0, -0.95, 0.0, 0.10], [-0.50, -0.42, 0.50, -0.42],
			[-0.80, 0.20, -0.80, 0.50, -0.40, 0.92, 0.40, 0.92, 0.80, 0.50, 0.80, 0.20]],
	# Acelerar: dos puntas de flecha subiendo y su estela
	"acelerar": [[-0.70, -0.20, 0.0, -0.90, 0.70, -0.20], [-0.70, 0.45, 0.0, -0.25, 0.70, 0.45],
			[0.0, 0.55, 0.0, 0.95]],
	# Aturdir: una espiral cuadrada que encierra
	"aturdir": [[0.10, 0.05, 0.10, -0.32, -0.38, -0.32, -0.38, 0.45, 0.58, 0.45, 0.58, -0.80, -0.82, -0.80, -0.82, 0.92,
			0.30, 0.92]],
	# Contraataque: dos ganchos que se devuelven el golpe
	"contraataque": [[-0.80, 0.05, -0.80, -0.62, 0.55, -0.62], [0.20, -0.95, 0.55, -0.62, 0.20, -0.29],
			[0.80, -0.05, 0.80, 0.62, -0.55, 0.62], [-0.20, 0.95, -0.55, 0.62, -0.20, 0.29]],
	# Drenar: dos puntas que tiran hacia un núcleo
	"drenar": [[-0.95, -0.50, -0.42, 0.0, -0.95, 0.50], [0.95, -0.50, 0.42, 0.0, 0.95, 0.50],
			[0.0, -0.30, 0.22, 0.0, 0.0, 0.30, -0.22, 0.0, 0.0, -0.30], [0.0, -0.95, 0.0, -0.62], [0.0, 0.62, 0.0, 0.95]],
	# Sobrecarga: una celda llena con un rayo dentro y chispas arriba
	"sobrecarga": [[-0.50, -0.62, -0.50, 0.92, 0.50, 0.92, 0.50, -0.62], [0.16, -0.50, -0.20, 0.12, 0.20, 0.12, -0.16, 0.66],
			[-0.50, -0.62, -0.24, -0.95], [0.50, -0.62, 0.24, -0.95]],
	# Debilitar: una escalera que baja
	"debilitar": [[-0.90, -0.72, -0.28, -0.72, -0.28, -0.05, 0.34, -0.05, 0.34, 0.62, 0.92, 0.62],
			[0.62, 0.34, 0.92, 0.62, 0.62, 0.90]],
	# Quebrar: una barrera partida por una grieta
	"quebrar": [[-0.22, -0.85, -0.78, -0.85, -0.78, 0.25, -0.26, 0.76], [0.34, -0.85, 0.78, -0.85, 0.78, 0.25, 0.30, 0.72],
			[0.12, -1.0, -0.14, -0.36, 0.20, 0.02, -0.10, 0.50, 0.04, 0.96]],
	# Canalizar: un embudo que concentra la energía
	"canalizar": [[-0.82, -0.92, -0.82, -0.30, -0.26, 0.26, -0.26, 0.95], [0.82, -0.92, 0.82, -0.30, 0.26, 0.26, 0.26, 0.95],
			[0.0, -0.78, 0.0, -0.12], [0.0, 0.50, 0.0, 0.52]],
	# Remate: una hoja que cae, con su guarda
	"remate": [[0.0, -1.0, 0.0, 0.95], [-0.55, -0.50, 0.55, -0.50], [-0.42, 0.50, 0.0, 0.95, 0.42, 0.50],
			[-0.72, 0.05, -0.72, 0.07], [0.72, 0.05, 0.72, 0.07]],
}

## Trazos posibles de las runas pequeñas del anillo (puntos de una cuadrícula 3x3).
const _MINI := [
	[-1, -1, -1, 1], [1, -1, 1, 1], [0, -1, 0, 1], [-1, -1, 1, -1], [-1, 1, 1, 1], [-1, 0, 1, 0],
	[-1, -1, 0, 0], [0, 0, 1, -1], [-1, 1, 0, 0], [0, 0, 1, 1], [-1, 0, 0, -1], [0, 1, 1, 0],
]


static func color(id: String) -> Color:
	return COLOR.get(id, TURQUESA)


static func nombre(id: String) -> String:
	return String(Balance.GLIFOS[id]["nombre"]) if Balance.GLIFOS.has(id) else id.capitalize()


## Texto corto del efecto, sacado de balance.gd (así nunca se desincroniza).
static func efecto(id: String) -> String:
	var g: Dictionary = Balance.GLIFOS[id]
	match id:
		"rayo":
			return "%d de daño" % int(g["dano"])
		"escudo":
			return "Bloquea %s s" % _num(g["duracion"])
		"curar":
			return "+%d%% de vida" % int(round(float(g["porcentaje"]) * 100.0))
		"acelerar":
			return "Veloz %s s" % _num(g["duracion"])
		"aturdir":
			return "Paraliza %s s" % _num(g["duracion"])
		"contraataque":
			return "Devuelve el golpe"
		"remate":
			return "%d · x%s si débil" % [int(g["dano"]), _num(g["mult_si_debil"])]
		"drenar":
			return "Daña y cura %d" % int(g["dano"])
		"sobrecarga":
			return "Llena el Especial" if float(g["especial"]) >= 100.0 else "+%d de Especial" % int(g["especial"])
		"debilitar":
			return "Rival -%d%% %s s" % [int(round((1.0 - float(g["mult"])) * 100.0)), _num(g["duracion"])]
		"quebrar":
			return "Sin escudo ni cura"
		"canalizar":
			return "Energía x%s %s s" % [_num(g["mult"]), _num(g["duracion"])]
	return ""


## Frase completa de lo que hace el Glifo (pantalla de armar el mazo).
static func descripcion(id: String) -> String:
	var g: Dictionary = Balance.GLIFOS[id]
	match id:
		"rayo":
			return "Hace %d de daño directo al rival." % int(g["dano"])
		"escudo":
			return "Durante %s s bloquea todo el daño y los aturdimientos." % _num(g["duracion"])
		"curar":
			return "Voltrion recupera %d%% de su vida." % int(round(float(g["porcentaje"]) * 100.0))
		"acelerar":
			return "Durante %s s Voltrion ataca y se mueve más rápido." % _num(g["duracion"])
		"aturdir":
			return "Paraliza al rival %s s y le corta el Especial." % _num(g["duracion"])
		"contraataque":
			return "Devuelve más fuerte el próximo golpe o Glifo enemigo."
		"drenar":
			return "Hace %d de daño y Voltrion se cura lo mismo." % int(g["dano"])
		"sobrecarga":
			return "Llena la barra de Especial de Voltrion."
		"debilitar":
			return "Durante %s s el rival hace %d%% menos de daño." % [_num(g["duracion"]),
					int(round((1.0 - float(g["mult"])) * 100.0))]
		"quebrar":
			return "Quita al rival su Escudo y su Acelerar. Durante %s s no puede curarse ni protegerse." % _num(g["duracion"])
		"canalizar":
			return "Durante %s s tu energía se recarga x%s." % [_num(g["duracion"]), _num(g["mult"])]
		"remate":
			return "Hace %d de daño. x%s si el rival está aturdido o con poca vida." % [int(g["dano"]), _num(g["mult_si_debil"])]
	return ""


static func _num(v: Variant) -> String:
	var x := float(v)
	return str(int(x)) if is_equal_approx(x, round(x)) else ("%.1f" % x)


## Un trazo con puntas y esquinas redondeadas.
static func stroke(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	if pts.size() >= 2:
		ci.draw_polyline(pts, col, w, true)
	# Con color translúcido los círculos se verían como puntos más oscuros: se omiten.
	if w >= 2.5 and col.a > 0.85:
		for p in pts:
			ci.draw_circle(p, w * 0.5, col)


## Runa pequeña inventada a partir de un número (siempre sale la misma para el mismo número).
static func mini_rune(ci: CanvasItem, seed_n: int, c: Vector2, size: float, rot: float, col: Color, w: float) -> void:
	var h := hash(seed_n * 7919 + 101)
	var n := 3 + (h % 2)
	for k in n:
		var seg: Array = _MINI[(h >> (k * 5 + 1)) % _MINI.size()]
		var a := c + (Vector2(seg[0], seg[1]) * size * Vector2(0.62, 1.0)).rotated(rot)
		var b := c + (Vector2(seg[2], seg[3]) * size * Vector2(0.62, 1.0)).rotated(rot)
		ci.draw_line(a, b, col, w, true)


## Banda de runas entre dos círculos, como el anillo del anime.
static func rune_band(ci: CanvasItem, c: Vector2, r_out: float, r_in: float, count: int, col: Color, w: float,
		rot := 0.0, seed_n := 0) -> void:
	ci.draw_arc(c, r_out, 0, TAU, 72, col, w, true)
	ci.draw_arc(c, r_in, 0, TAU, 72, col, w, true)
	var mid := (r_out + r_in) * 0.5
	var size := (r_out - r_in) * 0.30
	for i in count:
		var a := rot + TAU * i / count
		mini_rune(ci, seed_n + i, c + Vector2.from_angle(a) * mid, size, a + PI * 0.5, col, maxf(1.0, w * 0.8))


## Doble anillo de cada Glifo. En tamaños pequeños se simplifica a marcas.
static func draw_ring(ci: CanvasItem, c: Vector2, r: float, col: Color, w: float, rot := 0.0) -> void:
	if r >= 44.0:
		rune_band(ci, c, r, r * 0.82, 12, Color(col, col.a * 0.9), maxf(1.5, w * 0.55), rot, 40)
	else:
		ci.draw_arc(c, r, 0, TAU, 32, col, maxf(1.5, w * 0.7), true)
		for i in 8:
			var d := Vector2.from_angle(rot + TAU * i / 8.0)
			ci.draw_line(c + d * r * 0.80, c + d * r * 0.92, Color(col, col.a * 0.7), maxf(1.0, w * 0.5), true)


static func draw_icon(ci: CanvasItem, id: String, c: Vector2, r: float, col: Color, w: float,
		ring := true, rot := 0.0) -> void:
	if ring:
		draw_ring(ci, c, r, col, w, rot)
	if not RUNAS.has(id):
		return
	var s := r * (0.55 if ring else 0.62)
	var sw := maxf(2.0, w * 1.35)
	var strokes: Array = RUNAS[id]
	var packed: Array[PackedVector2Array] = []
	for st in strokes:
		var pts := PackedVector2Array()
		for i in range(0, st.size(), 2):
			pts.append(c + Vector2(st[i], st[i + 1]) * s)
		packed.append(pts)
	# Brillo de neón: el mismo trazo más ancho y transparente por debajo.
	if r >= 30.0 and col.a > 0.3:
		for pts in packed:
			stroke(ci, pts, Color(col, col.a * 0.14), sw * 2.8)
		for pts in packed:
			stroke(ci, pts, Color(col, col.a * 0.22), sw * 1.8)
	for pts in packed:
		stroke(ci, pts, col, sw)
	# Centro claro, como un tubo de luz
	if r >= 44.0 and col.a > 0.6:
		for pts in packed:
			stroke(ci, pts, Color(1, 1, 1, col.a * 0.55), sw * 0.32)
