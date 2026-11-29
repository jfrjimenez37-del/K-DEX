class_name GlyphArt
extends RefCounted
## Dibujo provisional de cada Glifo (símbolos de energía dentro de un anillo
## roto, como runas de la civilización antigua). Todo se dibuja por código
## para poder cambiarlo luego por los Glifos reales del anime.

const COLOR := {
	"rayo": Color("ffd23f"),
	"escudo": Color("4fd8ff"),
	"curar": Color("5dff8f"),
	"acelerar": Color("ff9a3d"),
	"aturdir": Color("c98bff"),
	"contraataque": Color("ff6f91"),
	"remate": Color("ff3b3b"),
}


static func color(id: String) -> Color:
	return COLOR.get(id, Color.WHITE)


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
	return ""


static func _num(v: Variant) -> String:
	var x := float(v)
	return str(int(x)) if is_equal_approx(x, round(x)) else ("%.1f" % x)


## Anillo roto con marcas: el "marco" común de todos los Glifos.
static func draw_ring(ci: CanvasItem, c: Vector2, r: float, col: Color, w: float, rot := 0.0) -> void:
	for i in 3:
		var a0 := rot + TAU * i / 3.0 + 0.22
		ci.draw_arc(c, r, a0, a0 + TAU / 3.0 - 0.44, 14, col, w, true)
	for i in 3:
		var a := rot + TAU * i / 3.0
		var d := Vector2.from_angle(a)
		ci.draw_line(c + d * (r - w * 1.6), c + d * (r + w * 1.6), col, w, true)
	for i in 12:
		var a2 := -rot * 0.5 + TAU * i / 12.0
		var d2 := Vector2.from_angle(a2)
		ci.draw_line(c + d2 * (r * 0.80), c + d2 * (r * 0.86), Color(col, col.a * 0.55), maxf(1.0, w * 0.5), true)


static func draw_icon(ci: CanvasItem, id: String, c: Vector2, r: float, col: Color, w: float,
		ring := true, rot := 0.0) -> void:
	if ring:
		draw_ring(ci, c, r, col, w, rot)
	var s := r * 0.62
	match id:
		"rayo":
			var pts := PackedVector2Array([
				c + Vector2(0.22, -1.0) * s, c + Vector2(-0.50, 0.12) * s, c + Vector2(0.02, 0.12) * s,
				c + Vector2(-0.22, 1.0) * s, c + Vector2(0.50, -0.14) * s, c + Vector2(-0.02, -0.14) * s,
			])
			ci.draw_colored_polygon(pts, col)
		"escudo":
			var sh := PackedVector2Array()
			for p in [Vector2(0, -1.0), Vector2(0.78, -0.62), Vector2(0.70, 0.30), Vector2(0, 1.0),
					Vector2(-0.70, 0.30), Vector2(-0.78, -0.62), Vector2(0, -1.0)]:
				sh.append(c + p * s)
			ci.draw_polyline(sh, col, w, true)
			ci.draw_line(c + Vector2(0, -0.55) * s, c + Vector2(0, 0.5) * s, col, w, true)
			ci.draw_line(c + Vector2(-0.4, -0.15) * s, c + Vector2(0.4, -0.15) * s, col, w, true)
		"curar":
			var a := 0.26 * s
			var b := 0.85 * s
			ci.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-a, -b), c + Vector2(a, -b), c + Vector2(a, -a), c + Vector2(b, -a),
				c + Vector2(b, a), c + Vector2(a, a), c + Vector2(a, b), c + Vector2(-a, b),
				c + Vector2(-a, a), c + Vector2(-b, a), c + Vector2(-b, -a), c + Vector2(-a, -a),
			]), col)
		"acelerar":
			for i in 3:
				var y := (0.62 - i * 0.62) * s
				ci.draw_polyline(PackedVector2Array([
					c + Vector2(-0.62 * s, y + 0.34 * s), c + Vector2(0, y - 0.28 * s),
					c + Vector2(0.62 * s, y + 0.34 * s)]), col, w * 1.15, true)
		"aturdir":
			var sp := PackedVector2Array()
			for i in 34:
				var k := i / 33.0
				sp.append(c + Vector2.from_angle(k * TAU * 2.25 - 1.2) * (0.1 + 0.9 * k) * s)
			ci.draw_polyline(sp, col, w, true)
			ci.draw_circle(c, w * 1.1, col)
		"contraataque":
			for i in 2:
				var a0 := PI * i + 0.5
				ci.draw_arc(c, s * 0.78, a0, a0 + PI * 0.78, 12, col, w * 1.1, true)
				var tip := c + Vector2.from_angle(a0 + PI * 0.78) * s * 0.78
				var tang := Vector2.from_angle(a0 + PI * 0.78 + PI * 0.5)
				var nrm := Vector2.from_angle(a0 + PI * 0.78)
				ci.draw_colored_polygon(PackedVector2Array([
					tip + tang * s * 0.42, tip + nrm * s * 0.30, tip - nrm * s * 0.30]), col)
		"remate":
			for sx in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([
					c + Vector2(sx * -0.95, -0.95) * s, c + Vector2(sx * -0.70, -0.95) * s,
					c + Vector2(sx * 0.95, 0.80) * s, c + Vector2(sx * 0.95, 0.95) * s,
					c + Vector2(sx * 0.80, 0.95) * s, c + Vector2(sx * -0.95, -0.70) * s]), col)
			ci.draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -0.42) * s, c + Vector2(0.42, 0) * s,
				c + Vector2(0, 0.42) * s, c + Vector2(-0.42, 0) * s]), Color(1, 1, 1, col.a))
