class_name KodexView
extends Node2D
## Dibujo de un Kódex en la arena.
##
## IMÁGENES DEL ANIME: si existe  res://assets/kodex/voltrion.png  (o pantorma.png)
## se usa esa imagen (PNG con fondo transparente, personaje de cuerpo entero,
## mirando a la DERECHA, con los pies en el borde de abajo). Para prepararla
## desde un dibujo con fondo blanco: tools/prep_kodex.py. Si no existe, se
## dibuja una figura PROVISIONAL hecha por código.

const HEIGHT := 300.0     # alto en pantalla de la imagen real, en píxeles lógicos

## Color de cada Kódex (barras, golpes, borde luminoso). El dorado es de Voltrion.
const COLORES := {
	"voltrion": Color("ffc93c"),
	"pantorma": Color("8a8fff"),
	"rival2": Color("ff6b4a"),
}
## Kódex más grandes o más pequeños que lo normal.
const ESCALAS := {"rival2": 1.12}

var kind := "voltrion"
var tex: Texture2D
var sil_tex: Texture2D    # silueta blanca de la imagen (destello de golpe y estelas)
var face := 1.0           # 1 mira a la derecha, -1 a la izquierda
var main_col := Color.WHITE

# Estado que la pantalla principal actualiza cada cuadro
var st: int = Combat.St.CIRCLE
var st_t := 0.0
var flash := 0.0          # destello blanco al recibir un golpe (1 -> 0)
var shield := 0.0
var counter := 0.0
var haste := 0.0
var stun := 0.0
var charge := 0.0         # 0..1 mientras carga el Especial
var special_full := false
var dir := Vector2.UP     # hacia el rival
var vel := Vector2.ZERO
var anim := 0.0
var ko_t := -1.0
var weak := 0.0           # debilitado
var broken := 0.0         # quebrado
var size_mult := 1.0

var _polys: Array = []
var _sil := false      # true = dibujar solo la silueta (estelas)


func setup(k: String) -> void:
	kind = k
	main_col = color_de(k)
	size_mult = float(ESCALAS.get(k, 1.0))
	tex = null
	sil_tex = null
	var p := "res://assets/kodex/%s.png" % k
	if ResourceLoader.exists(p):
		tex = load(p)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_make_silhouette()


static func color_de(k: String) -> Color:
	return COLORES.get(k, Color("9aa7c7"))


func _make_silhouette() -> void:
	var img := tex.get_image()
	if img == null:
		return
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.clear_mipmaps()
	img.resize(maxi(1, img.get_width() / 2), maxi(1, img.get_height() / 2), Image.INTERPOLATE_BILINEAR)
	var data := img.get_data()
	for i in range(0, data.size(), 4):
		data[i] = 255
		data[i + 1] = 255
		data[i + 2] = 255
	var out := Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)
	out.generate_mipmaps()
	sil_tex = ImageTexture.create_from_image(out)


func _process(delta: float) -> void:
	anim += delta
	flash = maxf(0.0, flash - delta * 5.0)
	if absf(dir.x) > 0.3 and st != Combat.St.KO:
		face = signf(dir.x)
	queue_redraw()


func _draw() -> void:
	_polys.clear()
	var ko := st == Combat.St.KO
	var ko_k := clampf(ko_t / 0.6, 0.0, 1.0) if ko else 0.0

	# Sombra
	draw_set_transform(Vector2(0, 4), 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 74.0, Color(0, 0, 0, 0.38))

	# Aura al cargar el Especial
	if charge > 0.0:
		draw_set_transform(Vector2(0, -90), 0.0, Vector2.ONE)
		var rr := 80.0 + 70.0 * charge
		for i in 3:
			draw_circle(Vector2.ZERO, rr * (1.0 - i * 0.22), Color(main_col, 0.10 + 0.08 * i))
		for i in 12:
			var a := anim * 3.0 + TAU * i / 12.0
			var d := Vector2.from_angle(a)
			var r0 := rr * (1.25 - 0.5 * fposmod(anim * 2.0 + i * 0.37, 1.0))
			draw_line(d * r0, d * (r0 + 26.0), Color(main_col, 0.85), 4.0, true)
	elif special_full and not ko:
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.32))
		draw_arc(Vector2.ZERO, 86.0 + 4.0 * sin(anim * 8.0), 0, TAU, 32, Color(main_col, 0.75), 5.0, true)

	# Estelas de velocidad
	if haste > 0.0 and vel.length() > 60.0 and not ko:
		var back := -vel.normalized()
		_sil = true
		for i in 3:
			draw_set_transform(back * (22.0 * (i + 1)), 0.0, Vector2.ONE * size_mult)
			_body(Color(GlyphArt.color("acelerar"), 0.20 - i * 0.05))
		_sil = false
		_polys.clear()

	# Cuerpo
	var sx := 1.0
	var sy := 1.0 + 0.022 * sin(anim * 3.2)
	var rot := 0.0
	var off := Vector2.ZERO
	match st:
		Combat.St.WINDUP:
			sx = 1.12
			sy = 0.86
			off = -dir * 10.0
		Combat.St.APPROACH, Combat.St.SP_DASH:
			sx = 0.94
			sy = 1.08
			rot = clampf(vel.x / 900.0, -0.3, 0.3)
		Combat.St.RECOVER:
			off = dir * 16.0 * maxf(0.0, 1.0 - st_t / 0.12)
		Combat.St.DODGE:
			rot = clampf(vel.x / 700.0, -0.5, 0.5)
		Combat.St.STUN:
			rot = 0.10 * sin(anim * 9.0)
			sy = 0.95
		Combat.St.SP_CHARGE:
			off = Vector2(randf_range(-3, 3), randf_range(-3, 3)) * charge
			sy = 0.92 + 0.04 * sin(anim * 30.0)
	if ko:
		rot = lerpf(0.0, PI * 0.5 * (1.0 if kind == "voltrion" else -1.0), ko_k)
		off = Vector2(0, -20.0 * sin(ko_k * PI))
	draw_set_transform(off, rot, Vector2(sx, sy) * size_mult)
	var alpha := 1.0 - 0.45 * ko_k
	# Debilitado: se ve apagado
	var wk := minf(1.0, weak / 0.4) if not ko else 0.0
	_body(Color(1.0 - 0.38 * wk, 1.0 - 0.28 * wk, 1.0 - 0.18 * wk, alpha))
	if flash > 0.0:
		if tex != null and sil_tex != null:
			draw_texture_rect(sil_tex, _tex_rect(), false, Color(1, 1, 1, flash * 0.85))
		for p in _polys:
			draw_colored_polygon(p, Color(1, 1, 1, flash * 0.85))

	# Efectos encima
	draw_set_transform(Vector2(0, -95), 0.0, Vector2.ONE)
	if shield > 0.0:
		var sc := GlyphArt.color("escudo")
		var k := minf(1.0, shield / 0.5)
		var hex := PackedVector2Array()
		for i in 7:
			hex.append(Vector2.from_angle(TAU * i / 6.0 + anim * 0.6) * 128.0)
		draw_colored_polygon(hex.slice(0, 6), Color(sc, 0.16 * k))
		draw_polyline(hex, Color(sc, 0.9 * k), 5.0, true)
		var hex2 := PackedVector2Array()
		for i in 7:
			hex2.append(Vector2.from_angle(TAU * i / 6.0 - anim * 0.9) * 108.0)
		draw_polyline(hex2, Color(sc, 0.4 * k), 2.5, true)
	if counter > 0.0:
		var cc := GlyphArt.color("contraataque")
		GlyphArt.draw_icon(self, "contraataque", Vector2.ZERO, 120.0, Color(cc, 0.75), 6.0, false, 0.0)
		for i in 2:
			var a0 := anim * 4.0 + PI * i
			draw_arc(Vector2.ZERO, 132.0, a0, a0 + 1.6, 14, Color(cc, 0.9), 5.0, true)
	if weak > 0.0 and not ko:
		# Flechas que caen a los lados
		var wc := GlyphArt.color("debilitar")
		for i in 4:
			var kx := -1.0 if i % 2 == 0 else 1.0
			var fall := fposmod(anim * 0.9 + i * 0.27, 1.0)
			var wp := Vector2(kx * (96.0 + 14.0 * (i / 2)), -70.0 + 130.0 * fall)
			var wa := sin(fall * PI) * minf(1.0, weak / 0.4)
			draw_polyline(PackedVector2Array([wp + Vector2(-11, -9), wp + Vector2(0, 5), wp + Vector2(11, -9)]),
					Color(wc, 0.9 * wa), 4.0, true)
	if broken > 0.0 and not ko:
		# Trozos de una barrera rota que giran alrededor
		var bc := GlyphArt.color("quebrar")
		var bk := minf(1.0, broken / 0.4)
		for i in 6:
			var a1 := TAU * i / 6.0 + anim * 0.5
			var rad := 132.0 + 10.0 * sin(anim * 3.0 + i * 1.7)
			var p1 := Vector2.from_angle(a1 + 0.14) * rad
			var p2 := Vector2.from_angle(a1 + 0.62) * (rad + 6.0 * sin(i * 2.1))
			draw_line(p1, p2, Color(bc, 0.85 * bk), 5.0, true)
			draw_line(p1, p1 * 0.86, Color(bc, 0.45 * bk), 3.0, true)
	if stun > 0.0 and not ko:
		var uc := GlyphArt.color("aturdir")
		for i in 3:
			var a := anim * 5.0 + TAU * i / 3.0
			var p := Vector2(cos(a) * 52.0, -118.0 + sin(a) * 14.0)
			_star(p, 13.0, Color(uc.lightened(0.3), 1.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Rectángulo donde va la imagen: pies en el origen; ancho negativo = espejo.
func _tex_rect() -> Rect2:
	var sz := tex.get_size()
	var w := HEIGHT * sz.x / sz.y
	return Rect2(Vector2(-w * 0.5, -HEIGHT), Vector2(w * face, HEIGHT))


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var rr := r if i % 2 == 0 else r * 0.42
		pts.append(c + Vector2.from_angle(TAU * i / 8.0 + anim * 3.0) * rr)
	draw_colored_polygon(pts, col)


# --- ayudas de dibujo -------------------------------------------------------

func _pv(a: Array, mirror := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size(), 2):
		out.append(Vector2(-a[i] if mirror else a[i], a[i + 1]))
	return out


func _p(a: Array, col: Color, tint: Color, edge := Color(0, 0, 0, 0), mirror := false) -> void:
	var pts := _pv(a, mirror)
	_polys.append(pts)
	draw_colored_polygon(pts, tint if _sil else Color(col, col.a * tint.a))
	if edge.a > 0.0 and not _sil:
		var loop := pts.duplicate()
		loop.append(pts[0])
		draw_polyline(loop, Color(edge, edge.a * tint.a), 2.0, true)


func _both(a: Array, col: Color, tint: Color, edge := Color(0, 0, 0, 0)) -> void:
	_p(a, col, tint, edge, false)
	_p(a, col, tint, edge, true)


func _line(a: Array, col: Color, tint: Color, w: float, mirror := false) -> void:
	if _sil:
		return
	draw_polyline(_pv(a, mirror), Color(col, col.a * tint.a), w, true)


## Normal: `tint` solo aporta la transparencia. Con `_sil` activo se dibuja la
## silueta entera del color `tint` (se usa para las estelas de velocidad).
func _body(tint: Color) -> void:
	if tex != null:
		var r := _tex_rect()
		if _sil and sil_tex != null:
			draw_texture_rect(sil_tex, r, false, tint)
			return
		if sil_tex != null:
			# Borde luminoso para que el personaje resalte sobre el fondo oscuro
			var rim := Color(main_col, 0.55 * tint.a)
			for i in 8:
				var o := Vector2.from_angle(TAU * i / 8.0) * 3.5
				draw_texture_rect(sil_tex, Rect2(r.position + o, r.size), false, rim)
		draw_texture_rect(tex, r, false, tint)
		return
	match kind:
		"voltrion":
			_voltrion(tint)
		"pantorma":
			_pantorma(tint)
		_:
			_rival2(tint)


# --- VOLTRION provisional: felino-caballero negro, venas doradas, melena de cuchillas

func _voltrion(tint: Color) -> void:
	var black := Color("15151d")
	var plate := Color("262633")
	var edge := Color("4a4a60")
	var gold := Color("ffc93c")
	var steel := Color("aab3c6")
	var glow := 0.75 + 0.25 * sin(anim * 5.0)
	var g2 := gold.lerp(Color("fff6c2"), glow - 0.5)

	# Cola con cuchilla
	_line([24, -74, 58, -70, 84, -86, 96, -112], black.lightened(0.08), tint, 11.0)
	_p([90, -108, 104, -150, 112, -106], steel, tint, gold)

	# Melena de cuchillas (detrás de la cabeza)
	var hc := Vector2(0, -180)
	for i in 9:
		var a := deg_to_rad(-180.0 + i * 22.5)
		var d := Vector2.from_angle(a)
		var n := Vector2(-d.y, d.x)
		var ln := (84.0 if i % 2 == 0 else 62.0) + 3.0 * sin(anim * 4.0 + i)
		var b := hc + d * 22.0
		var tip := hc + d * ln
		_p([b.x + n.x * 10, b.y + n.y * 10, tip.x, tip.y, b.x - n.x * 10, b.y - n.y * 10],
				steel if i % 2 == 0 else steel.darkened(0.25), tint, gold)

	# Piernas y botas
	_both([-40, -80, -8, -80, -10, -10, -44, -10], black, tint, edge)
	_both([-50, -14, -6, -14, -4, 0, -54, 0], plate, tint, edge)
	_both([-54, 0, -50, -10, -44, 0], gold, tint)
	# Brazos y guanteletes
	_both([-76, -128, -52, -132, -50, -82, -72, -78], black, tint, edge)
	_both([-80, -84, -46, -86, -44, -58, -82, -56], plate, tint, edge)
	_both([-82, -56, -76, -44, -70, -56, -64, -44, -58, -56], gold, tint)
	# Torso
	_p([-50, -152, 50, -152, 38, -74, -38, -74], black, tint, edge)
	_p([-32, -144, 32, -144, 22, -92, 0, -82, -22, -92], plate, tint, edge)
	# Hombreras con púa
	_both([-46, -156, -90, -146, -80, -120, -46, -130], plate, tint, edge)
	_both([-90, -146, -106, -172, -72, -150], steel, tint, gold)
	# Cabeza
	_both([-34, -196, -42, -236, -12, -208], black, tint, edge)
	_both([-32, -202, -38, -226, -18, -208], gold.darkened(0.2), tint)
	_p([-38, -192, -30, -208, 30, -208, 38, -192, 28, -162, 0, -148, -28, -162], black, tint, edge)
	_p([-16, -208, 0, -216, 16, -208, 0, -196], plate, tint, gold)

	# Venas doradas y ojos (solo con colores normales)
	_line([0, -144, -8, -126, 6, -112, -5, -96, 0, -82], g2, tint, 3.5)
	_line([-8, -126, -30, -134, -46, -146], g2, tint, 2.5)
	_line([-8, -126, -30, -134, -46, -146], g2, tint, 2.5, true)
	_line([-24, -78, -30, -52, -22, -34, -28, -14], g2, tint, 2.5)
	_line([-24, -78, -30, -52, -22, -34, -28, -14], g2, tint, 2.5, true)
	_line([-64, -126, -58, -106, -66, -90], g2, tint, 2.5)
	_line([-64, -126, -58, -106, -66, -90], g2, tint, 2.5, true)
	if not _sil:
		for m in [false, true]:
			draw_colored_polygon(_pv([-26, -188, -8, -180, -10, -173, -24, -178], m), Color(g2, tint.a))
		draw_colored_polygon(_pv([-5, -166, 5, -166, 0, -158]), Color(gold, tint.a))


# --- PANTORMA provisional: pantera violeta agazapada, ojos magenta

func _pantorma(tint: Color) -> void:
	var body := Color("2b1746")
	var dark := Color("1c0e30")
	var light := Color("41246b")
	var edge := Color("6a3fa8")
	var mag := Color("ff3fd0")
	var glow := 0.75 + 0.25 * sin(anim * 4.0 + 1.0)
	var m2 := mag.lerp(Color("ffd0f5"), glow - 0.5)
	var sway := 10.0 * sin(anim * 2.4)

	# Cola
	_line([46, -74, 86, -70, 112, -98, 104 + sway, -138, 124 + sway, -164], body.lightened(0.05), tint, 13.0)
	_p([112 + sway, -160, 130 + sway, -190, 136 + sway, -158], mag, tint)
	# Lomo
	_p([-74, -70, -60, -112, 0, -128, 60, -112, 74, -70, 56, -28, -56, -28], dark, tint, edge)
	# Hombros
	_both([-80, -98, -58, -124, -30, -108, -34, -70, -76, -70], light, tint, edge)
	# Patas delanteras y garras
	_both([-70, -84, -36, -84, -32, -12, -70, -12], body, tint, edge)
	_both([-78, -16, -26, -16, -24, 0, -80, 0], light, tint, edge)
	_both([-78, 0, -72, -12, -66, 0, -60, -12, -54, 0, -48, -12, -42, 0], Color("f4e9ff"), tint)
	# Orejas
	_both([-46, -122, -56, -152, -22, -134], body, tint, edge)
	_both([-44, -128, -50, -144, -30, -134], mag.darkened(0.35), tint)
	# Cabeza
	_p([-46, -112, -30, -132, 30, -132, 46, -112, 40, -78, 16, -54, -16, -54, -40, -78], body, tint, edge)
	_p([-18, -80, 18, -80, 12, -58, -12, -58], light, tint)

	_line([0, -130, 0, -108], m2, tint, 3.5)
	_line([-14, -128, -10, -112], m2, tint, 2.5)
	_line([-14, -128, -10, -112], m2, tint, 2.5, true)
	_line([-62, -116, -52, -100, -58, -84], m2, tint, 2.5)
	_line([-62, -116, -52, -100, -58, -84], m2, tint, 2.5, true)
	if not _sil:
		for m in [false, true]:
			draw_colored_polygon(_pv([-34, -104, -10, -94, -12, -86, -30, -92], m), Color(m2, tint.a))
			draw_colored_polygon(_pv([-10, -62, -6, -48, -2, -62], m), Color(1, 1, 1, tint.a))
		draw_colored_polygon(_pv([-6, -76, 6, -76, 0, -68]), Color(mag, tint.a))


# --- RIVAL 2 provisional: coloso de roca con grietas de lava, lento y pesado

func _rival2(tint: Color) -> void:
	var rock := Color("2a2326")
	var plate := Color("3d3236")
	var edge := Color("6b5257")
	var lava := Color("ff6b4a")
	var glow := 0.75 + 0.25 * sin(anim * 3.0)
	var l2 := lava.lerp(Color("ffd9a8"), glow - 0.5)

	# Piernas cortas y anchas
	_both([-62, -70, -14, -70, -10, 0, -70, 0], rock, tint, edge)
	_both([-74, -14, -8, -14, -6, 0, -78, 0], plate, tint, edge)
	# Brazos enormes y puños
	_both([-118, -150, -70, -160, -64, -60, -112, -44], rock, tint, edge)
	_both([-126, -64, -62, -70, -58, -20, -130, -14], plate, tint, edge)
	# Torso
	_p([-80, -176, 80, -176, 66, -62, -66, -62], rock, tint, edge)
	_p([-50, -160, 50, -160, 36, -92, 0, -78, -36, -92], plate, tint, edge)
	# Hombros de roca
	_both([-70, -186, -128, -170, -122, -132, -68, -142], plate, tint, edge)
	_both([-128, -170, -112, -200, -92, -178], rock, tint, lava)
	# Cabeza pequeña, hundida entre los hombros, con cuernos
	_both([-30, -206, -40, -232, -16, -208], plate, tint, edge)
	_p([-30, -206, 30, -206, 36, -180, 20, -160, -20, -160, -36, -180], rock, tint, edge)

	# Grietas de lava y ojos
	_line([0, -156, -10, -134, 8, -116, -4, -96, 0, -80], l2, tint, 4.0)
	_line([-10, -134, -34, -140], l2, tint, 3.0)
	_line([-10, -134, -34, -140], l2, tint, 3.0, true)
	_line([-96, -140, -88, -110, -98, -84], l2, tint, 3.0)
	_line([-96, -140, -88, -110, -98, -84], l2, tint, 3.0, true)
	_line([-40, -58, -46, -36, -38, -18], l2, tint, 3.0)
	_line([-40, -58, -46, -36, -38, -18], l2, tint, 3.0, true)
	if not _sil:
		for m in [false, true]:
			draw_colored_polygon(_pv([-24, -191, -8, -185, -10, -178, -22, -182], m), Color(l2, tint.a))
