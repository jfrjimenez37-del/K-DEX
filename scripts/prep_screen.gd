class_name PrepScreen
extends RefCounted
## Pantallas de antes de la pelea:
##   "prep" -> Preparar pelea: eliges rival, dificultad y ves tu mazo.
##   "mazo" -> Tu mazo: eliges tus 8 Glifos entre los 12.
## Lo elegido se guarda en el celular (scripts/ajustes.gd).
## Se dibuja con las ayudas de la pantalla principal (main.gd).

const C_DIF := {"facil": Color("3df5d0"), "normal": Color("38b6ff"), "dificil": Color("ff4d5e")}

var m                              # pantalla principal
var rival := ""
var dificultad := ""
var mazo: Array = []
var modo := "prep"
var sel := ""                      # Glifo marcado en el editor
var deny := 0.0                    # temblor de "no se puede"
var deny_what := ""
var t := 0.0
var modo_t := 0.0                  # tiempo desde que se cambió de pantalla (evita toques dobles)

var V := Vector2(720, 1280)
var y0 := 36.0
var rival_rects: Array[Rect2] = []
var dif_rects: Array[Rect2] = []
var row_rect := Rect2()            # fila con tu mazo en "prep"
var deck_rect := Rect2()           # botón CAMBIAR MAZO
var fight_rect := Rect2()          # botón ¡PELEAR!
var slot_rects: Array[Rect2] = []  # las 8 cartas del mazo en el editor
var cell_rects: Array[Rect2] = []  # los 12 Glifos
var info_rect := Rect2()
var done_rect := Rect2()           # botón LISTO
var _tex := {}


func _init(main) -> void:
	m = main
	var a := Ajustes.cargar()
	rival = a["rival"]
	dificultad = a["dificultad"]
	mazo = a["mazo"]
	for id in Balance.RIVALES_ORDEN:
		var p := "res://assets/kodex/%s.png" % id
		if ResourceLoader.exists(p):
			_tex[id] = load(p)


func setup() -> Dictionary:
	return {"rival": rival, "dificultad": dificultad, "mazo": mazo.duplicate()}


func guardar() -> void:
	Ajustes.guardar(setup())


func update(dt: float) -> void:
	t += dt
	modo_t += dt
	deny = maxf(0.0, deny - dt * 4.0)


func layout(view: Vector2, top_pad: float, bottom_pad: float) -> void:
	V = view
	var px := 28.0
	var bw := V.x - px * 2.0
	y0 = top_pad + 20.0
	# --- Preparar pelea ---
	fight_rect = Rect2(V.x * 0.5 - 260.0, V.y - bottom_pad - 150.0, 520.0, 120.0)
	var oy := clampf((fight_rect.position.y - (y0 + 866.0) - 44.0) * 0.4, 0.0, 130.0)   # pantallas altas
	var y := y0 + oy
	var n := Balance.RIVALES_ORDEN.size()
	var rw := (bw - 16.0 * (n - 1)) / n
	rival_rects.clear()
	for i in n:
		rival_rects.append(Rect2(px + i * (rw + 16.0), y + 146.0, rw, 330.0))
	var nd := Balance.DIFICULTAD_ORDEN.size()
	var dw := (bw - 14.0 * (nd - 1)) / nd
	dif_rects.clear()
	for i in nd:
		dif_rects.append(Rect2(px + i * (dw + 14.0), y + 542.0, dw, 86.0))
	row_rect = Rect2(px, y + 694.0, bw, 84.0)
	deck_rect = Rect2(V.x * 0.5 - 190.0, y + 792.0, 380.0, 74.0)
	# --- Tu mazo ---
	var cap := Ajustes.tamano()
	var sw := 76.0
	var gap := (bw - sw * cap) / maxf(1.0, cap - 1.0)
	slot_rects.clear()
	for i in cap:
		slot_rects.append(Rect2(px + i * (sw + gap), y0 + 112.0, sw, sw))
	var cols := 3
	var cw := (bw - 14.0 * (cols - 1)) / cols
	cell_rects.clear()
	for i in Balance.GLIFOS_ORDEN.size():
		cell_rects.append(Rect2(px + (i % cols) * (cw + 14.0), y0 + 264.0 + (i / cols) * 160.0, cw, 148.0))
	var rows := int(ceil(float(Balance.GLIFOS_ORDEN.size()) / cols))
	info_rect = Rect2(px, y0 + 264.0 + rows * 160.0 + 2.0, bw, 112.0)
	done_rect = Rect2(V.x * 0.5 - 220.0, maxf(info_rect.end.y + 14.0, V.y - bottom_pad - 130.0), 440.0, 104.0)


# ------------------------------------------------------------------ toques ----

## Devuelve "pelear" cuando se toca ¡PELEAR! con un mazo completo.
func tap(p: Vector2) -> String:
	# Justo después de cambiar de pantalla se ignoran los toques: LISTO y ¡PELEAR!
	# están en el mismo sitio y un doble toque empezaría la pelea sin querer.
	if modo_t < 0.3:
		return ""
	if modo == "mazo":
		_tap_mazo(p)
		return ""
	for i in rival_rects.size():
		if rival_rects[i].has_point(p):
			rival = Balance.RIVALES_ORDEN[i]
			guardar()
			m.snd("tick", 1.1)
			return ""
	for i in dif_rects.size():
		if dif_rects[i].grow(6.0).has_point(p):
			dificultad = Balance.DIFICULTAD_ORDEN[i]
			guardar()
			m.snd("tick", 1.0 + 0.12 * i)
			return ""
	if deck_rect.grow(8.0).has_point(p) or row_rect.has_point(p):
		modo = "mazo"
		modo_t = 0.0
		sel = ""
		m.snd("tick")
		return ""
	if fight_rect.grow(10.0).has_point(p):
		if Ajustes.mazo_valido(mazo):
			return "pelear"
		_no("pelear")
	return ""


func _tap_mazo(p: Vector2) -> void:
	for i in slot_rects.size():
		if slot_rects[i].grow(3.0).has_point(p):
			if i < mazo.size():
				sel = mazo[i]
				mazo.remove_at(i)
				m.snd("tick", 0.85)
			return
	for i in cell_rects.size():
		if cell_rects[i].has_point(p):
			var id: String = Balance.GLIFOS_ORDEN[i]
			sel = id
			if Ajustes.puede_anadir(mazo, id):
				mazo.append(id)
				m.snd("tick", 1.2)
			else:
				_no(id)
			return
	if done_rect.grow(10.0).has_point(p):
		if Ajustes.mazo_valido(mazo):
			guardar()
			modo = "prep"
			modo_t = 0.0
			m.snd("ready")
		else:
			_no("listo")


func _no(what: String) -> void:
	deny = 1.0
	deny_what = what
	m.snd("deny")


func _shake(what: String) -> float:
	return sin(deny * 22.0) * 9.0 * deny if deny_what == what else 0.0


# ------------------------------------------------------------------ dibujo ----

func draw(ci: CanvasItem) -> void:
	if modo == "mazo":
		_draw_mazo(ci)
	else:
		_draw_prep(ci)


func _button(ci: CanvasItem, r: Rect2, label: String, col: Color, size: int, enabled := true, pulse := true) -> void:
	var pul := 0.5 + 0.5 * sin(t * 5.0) if (pulse and enabled) else 0.0
	var br := r.grow(3.0 * pul)
	if enabled:
		m._rrect(ci, br.grow(8.0), Color(col, 0.22 * pul), 30.0)
		m._rrect(ci, br, col, 22.0, Color.WHITE, 4.0)
		m._text(ci, m.F_BIG, label, br.position + Vector2(br.size.x * 0.5, br.size.y * 0.5 + size * 0.36), size, m.C_INK, 1)
	else:
		m._rrect(ci, br, Color("161d33"), 22.0, Color("3a4566"), 3.0)
		m._text(ci, m.F_BIG, label, br.position + Vector2(br.size.x * 0.5, br.size.y * 0.5 + size * 0.36), size, Color("5d6a8c"), 1)


func _draw_prep(ci: CanvasItem) -> void:
	var cx := V.x * 0.5
	var px := 28.0
	var top := rival_rects[0].position.y - 146.0
	m._text(ci, m.F_BIG, "PREPARAR PELEA", Vector2(cx, top + 72.0), 76, m.C_VOLT, 1, 12, m.C_INK)
	m._text(ci, m.F_UI, "RIVAL", Vector2(px + 4.0, top + 134.0), 24, Color("93a3c8"))
	for i in rival_rects.size():
		_draw_rival(ci, rival_rects[i], Balance.RIVALES_ORDEN[i])
	m._text(ci, m.F_UI, "DIFICULTAD", Vector2(px + 4.0, dif_rects[0].position.y - 12.0), 24, Color("93a3c8"))
	for i in dif_rects.size():
		var id: String = Balance.DIFICULTAD_ORDEN[i]
		var on := id == dificultad
		var col: Color = C_DIF.get(id, Color.WHITE)
		var r := dif_rects[i]
		if on:
			m._rrect(ci, r.grow(5.0), Color(col, 0.25), 20.0)
			m._rrect(ci, r, col, 16.0, Color.WHITE, 3.0)
		else:
			m._rrect(ci, r, Color("0f1830"), 16.0, Color(col, 0.45), 3.0)
		m._text(ci, m.F_BIG, String(Balance.DIFICULTAD[id]["nombre"]).to_upper(), r.position + Vector2(r.size.x * 0.5, 58.0), 40,
				m.C_INK if on else Color(col, 0.75), 1)
	# Tu mazo
	m._text(ci, m.F_UI, "TU MAZO (%d)" % mazo.size(), Vector2(px + 4.0, row_rect.position.y - 12.0), 24, Color("93a3c8"))
	m._rrect(ci, row_rect, Color("0b1226"), 14.0, Color("27365c"), 2.0)
	var cap := Ajustes.tamano()
	var step := row_rect.size.x / cap
	for i in cap:
		var c := Vector2(row_rect.position.x + step * (i + 0.5), row_rect.get_center().y)
		if i < mazo.size():
			var gid: String = mazo[i]
			ci.draw_circle(c, 34.0, Color(GlyphArt.color(gid), 0.12))
			GlyphArt.draw_icon(ci, gid, c, 31.0, GlyphArt.color(gid), 3.0)
		else:
			ci.draw_arc(c, 28.0, 0, TAU, 24, Color("3a4566"), 2.0, true)
	var dr := deck_rect
	m._rrect(ci, dr, Color("0f1830"), 16.0, Color(m.C_GLYPH, 0.9), 3.0)
	m._text(ci, m.F_BIG, "CAMBIAR MAZO", dr.position + Vector2(dr.size.x * 0.5, 51.0), 38, m.C_GLYPH, 1)
	var fr := fight_rect
	fr.position.x += _shake("pelear")
	_button(ci, fr, "¡PELEAR!", m.C_VOLT, 84, Ajustes.mazo_valido(mazo))


func _draw_rival(ci: CanvasItem, r: Rect2, id: String) -> void:
	var on := id == rival
	var col := KodexView.color_de(id)
	var k: Dictionary = Balance.RIVALES[id]["kodex"]
	if on:
		m._rrect(ci, r.grow(6.0), Color(col, 0.22 + 0.10 * sin(t * 5.0)), 24.0)
	m._rrect(ci, r, Color("121b38") if on else Color("0b1124"), 18.0, Color(col, 1.0 if on else 0.35), 4.0 if on else 2.0)
	var mod := 1.0 if on else 0.55
	var area := Rect2(r.position + Vector2(14.0, 14.0), Vector2(r.size.x - 28.0, 196.0))
	ci.draw_circle(area.get_center() + Vector2(0, 16.0), 84.0, Color(col, 0.13 * mod))
	if _tex.has(id):
		var tx: Texture2D = _tex[id]
		var sz := tx.get_size()
		var h := area.size.y
		var w := h * sz.x / sz.y
		if w > area.size.x:
			w = area.size.x
			h = w * sz.y / sz.x
		ci.draw_texture_rect(tx, Rect2(area.get_center() - Vector2(w, h) * 0.5, Vector2(w, h)), false, Color(mod, mod, mod, 1.0))
	else:
		# Sin dibujo todavía
		ci.draw_arc(area.get_center() + Vector2(0, 16.0), 70.0, 0, TAU, 40, Color(col, 0.8 * mod), 4.0, true)
		m._text(ci, m.F_BIG, "?", area.get_center() + Vector2(0, 56.0), 120, Color(col, mod), 1, 8, m.C_INK)
	var cx := r.position.x + r.size.x * 0.5
	m._text(ci, m.F_BIG, String(k["nombre"]).to_upper(), Vector2(cx, r.position.y + 256.0), 46, Color(col, 0.55 + 0.45 * mod), 1, 8, m.C_INK)
	m._text(ci, m.F_UI, String(Balance.RIVALES[id]["estilo"]), Vector2(cx, r.position.y + 288.0), 24, Color(1, 1, 1, 0.45 + 0.45 * mod), 1)
	m._text(ci, m.F_UI, "Vida %d" % int(k["vida"]), Vector2(cx, r.position.y + 314.0), 20, Color(0.58, 0.64, 0.78, mod), 1)


func _draw_mazo(ci: CanvasItem) -> void:
	var px := 28.0
	var cap := Ajustes.tamano()
	var full := mazo.size() >= cap
	m._text(ci, m.F_BIG, "TU MAZO", Vector2(px, y0 + 62.0), 68, m.C_VOLT, 0, 10, m.C_INK)
	m._text(ci, m.F_UI, "%d/%d" % [mazo.size(), cap], Vector2(V.x - px, y0 + 60.0), 62,
			m.C_GLYPH if full else Color("ff7b7b"), 2, 8, m.C_INK)
	var sum := 0.0
	for id in mazo:
		sum += float(Balance.GLIFOS[id]["costo"])
	var sub := "Costo medio %.1f" % (sum / mazo.size()) if not mazo.is_empty() else "Mazo vacío"
	m._text(ci, m.F_UI, sub + "  ·  toca una carta para quitarla", Vector2(px + 2.0, y0 + 96.0), 22, Color("93a3c8"))
	for i in slot_rects.size():
		var r := slot_rects[i]
		if i < mazo.size():
			var gid: String = mazo[i]
			var gc := GlyphArt.color(gid)
			m._rrect(ci, r, Color("0f1830"), 12.0, Color(gc, 0.9), 3.0)
			GlyphArt.draw_icon(ci, gid, r.get_center() + Vector2(0, -4.0), 27.0, gc, 3.0)
			m._text(ci, m.F_UI, str(int(Balance.GLIFOS[gid]["costo"])), r.position + Vector2(r.size.x - 8.0, r.size.y - 6.0), 22, m.C_ENERGY, 2, 5, m.C_INK)
		else:
			m._rrect(ci, r, Color("0a0f1e"), 12.0, Color("2a3555"), 2.0)
			m._text(ci, m.F_BIG, "+", r.get_center() + Vector2(0, 16.0), 44, Color("2f3c62"), 1)
	m._text(ci, m.F_UI, "GLIFOS  ·  toca para añadir", Vector2(px + 2.0, cell_rects[0].position.y - 12.0), 22, Color("93a3c8"))
	for i in cell_rects.size():
		_draw_cell(ci, cell_rects[i], Balance.GLIFOS_ORDEN[i])
	# Qué hace el Glifo marcado
	m._rrect(ci, info_rect, Color("0b1226"), 14.0, Color("27365c"), 2.0)
	if sel != "" and Balance.GLIFOS.has(sel):
		var sc := GlyphArt.color(sel)
		m._text(ci, m.F_BIG, "%s  ·  COSTO %d" % [GlyphArt.nombre(sel).to_upper(), int(Balance.GLIFOS[sel]["costo"])],
				info_rect.position + Vector2(18.0, 40.0), 32, sc)
		# Por qué no se puede añadir
		var why := ""
		if mazo.count(sel) >= Ajustes.copias_max(sel):
			why = "MÁXIMO %d" % Ajustes.copias_max(sel)
		elif full:
			why = "MAZO LLENO"
		if why != "":
			m._text(ci, m.F_UI, why, info_rect.position + Vector2(info_rect.size.x - 18.0, 38.0), 24, Color("ff7b7b"), 2)
		ci.draw_multiline_string(m.F_UI, info_rect.position + Vector2(18.0, 68.0), GlyphArt.descripcion(sel),
				HORIZONTAL_ALIGNMENT_LEFT, info_rect.size.x - 36.0, 24, 2, Color("e2ecff"))
	else:
		m._text(ci, m.F_UI, "Toca un Glifo para ver qué hace y añadirlo a tu mazo.", info_rect.position + Vector2(18.0, 50.0), 24, Color("93a3c8"))
		var unicos: Array = []
		for u in Balance.MAZO_REGLAS["unicos"]:
			unicos.append(GlyphArt.nombre(u))
		m._text(ci, m.F_UI, "Puedes repetir un Glifo hasta %d veces. Solo una: %s." % [int(Balance.MAZO_REGLAS["copias_max"]), ", ".join(unicos)],
				info_rect.position + Vector2(18.0, 82.0), 22, Color("6f7fa6"))
	var dr := done_rect
	dr.position.x += _shake("listo")
	_button(ci, dr, "LISTO" if full else "FALTAN %d" % (cap - mazo.size()), m.C_VOLT, 68, full)


func _draw_cell(ci: CanvasItem, r0: Rect2, id: String) -> void:
	var r := r0
	r.position.x += _shake(id)
	var col := GlyphArt.color(id)
	var have := mazo.count(id)
	var mx := Ajustes.copias_max(id)
	var can := Ajustes.puede_anadir(mazo, id)
	var mod := 1.0 if (can or have > 0) else 0.45
	var is_sel := id == sel
	if is_sel:
		m._rrect(ci, r.grow(5.0), Color(1, 1, 1, 0.16), 18.0)
	m._rrect(ci, r, Color("111b36") if have > 0 else Color("0b1124"), 14.0,
			Color.WHITE if is_sel else Color(col, 0.95 if have > 0 else 0.35 * mod + 0.1), 3.0)
	var c := r.position + Vector2(r.size.x * 0.5, 54.0)
	ci.draw_circle(c, 44.0, Color(col, 0.12 * mod))
	GlyphArt.draw_icon(ci, id, c, 44.0, Color(col, mod) if mod >= 1.0 else col.darkened(0.5), 4.0)
	var name := GlyphArt.nombre(id).to_upper()
	m._text(ci, m.F_BIG, name, r.position + Vector2(r.size.x * 0.5, 126.0), 28 if name.length() < 11 else 23,
			Color(1, 1, 1, 0.45 + 0.55 * mod), 1, 5, m.C_INK)
	# Costo
	var bc := r.position + Vector2(26.0, 26.0)
	ci.draw_colored_polygon(PackedVector2Array([bc + Vector2(0, -22), bc + Vector2(22, 0), bc + Vector2(0, 22), bc + Vector2(-22, 0)]), m.C_INK)
	ci.draw_colored_polygon(PackedVector2Array([bc + Vector2(0, -17), bc + Vector2(17, 0), bc + Vector2(0, 17), bc + Vector2(-17, 0)]),
			m.C_ENERGY if mod >= 1.0 else Color("5b5a80"))
	m._text(ci, m.F_UI, str(int(Balance.GLIFOS[id]["costo"])), bc + Vector2(0, 9.0), 27, m.C_INK, 1)
	# Cuántas llevas
	var pill := Rect2(r.end.x - 70.0, r.position.y + 8.0, 62.0, 32.0)
	m._rrect(ci, pill, Color(col, 0.9) if have > 0 else Color("18223f"), 10.0)
	m._text(ci, m.F_UI, "%d/%d" % [have, mx], pill.position + Vector2(pill.size.x * 0.5, 25.0), 24,
			m.C_INK if have > 0 else Color("6f7fa6"), 1)
