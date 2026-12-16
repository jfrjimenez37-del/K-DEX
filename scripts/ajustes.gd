class_name Ajustes
extends RefCounted
## Lo que el jugador elige antes de pelear (mazo, rival y dificultad) y cómo
## se guarda en el celular. Las reglas del mazo vienen de balance.gd.
##
## Si el archivo guardado está dañado, o es de otra versión con Glifos que ya
## no existen, se vuelve a lo de por defecto en vez de fallar.

const RUTA := "user://kodex_ajustes.json"


## Cuántas copias de un Glifo caben en el mazo.
static func copias_max(id: String) -> int:
	var r: Dictionary = Balance.MAZO_REGLAS
	return 1 if id in r["unicos"] else int(r["copias_max"])


static func tamano() -> int:
	return int(Balance.MAZO_REGLAS["tamano"])


static func mazo_valido(m: Variant) -> bool:
	if not (m is Array) or m.size() != tamano():
		return false
	for c in m:
		if not (c is String) or not Balance.GLIFOS.has(c):
			return false
		if m.count(c) > copias_max(c):
			return false
	return true


static func puede_anadir(m: Array, id: String) -> bool:
	return Balance.GLIFOS.has(id) and m.size() < tamano() and m.count(id) < copias_max(id)


static func por_defecto() -> Dictionary:
	return {
		"mazo": Balance.MAZO_INICIAL.duplicate(),
		"rival": Balance.RIVALES_ORDEN[0],
		"dificultad": Balance.DIFICULTAD_ORDEN[0],
	}


## Devuelve siempre unos ajustes completos y válidos, venga lo que venga.
static func limpiar(d: Variant) -> Dictionary:
	var out := por_defecto()
	if not (d is Dictionary):
		return out
	var m: Variant = d.get("mazo")
	if mazo_valido(m):
		out["mazo"] = (m as Array).duplicate()
	var r: Variant = d.get("rival")
	if r is String and Balance.RIVALES.has(r):
		out["rival"] = r
	var n: Variant = d.get("dificultad")
	if n is String and Balance.DIFICULTAD.has(n):
		out["dificultad"] = n
	return out


static func cargar(ruta := RUTA) -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return por_defecto()
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(ruta)) != OK:
		return por_defecto()
	return limpiar(json.data)


static func guardar(d: Dictionary, ruta := RUTA) -> void:
	var fa := FileAccess.open(ruta, FileAccess.WRITE)
	if fa == null:
		return
	fa.store_string(JSON.stringify(limpiar(d)))
	fa.close()
