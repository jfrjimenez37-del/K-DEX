class_name Balance
extends RefCounted
## ============================================================================
##  KÓDEX — BALANCE DE LA PELEA
##  TODOS los números del juego están en este archivo. Cambia un número,
##  vuelve a generar el APK y la pelea cambia. No hay números escondidos en
##  ningún otro lado.
##
##  Tiempos en segundos. Daños y vida en puntos.
## ============================================================================


## ---------------------------------------------------------------- LA PELEA --
const PELEA := {
	"furia_inicio": 85.0,          # a partir de este segundo todos los golpes duelen más
	"furia_mult": 1.5,             # cuánto más duelen al entrar en furia (1.5 = +50%)
	"furia_extra_por_seg": 0.08,   # y cuánto sigue subiendo cada segundo después
	"tiempo_max": 120.0,           # tope duro: si se llega aquí gana quien tenga más vida
}


## ------------------------------------------------- TU ENERGÍA (guantelete) --
const ENERGIA := {
	"max": 10,
	"inicial": 4.0,
	"recarga_por_seg": 0.667,      # 0.667 = 1 punto cada 1.5 s
}

const MANO := 3                    # cuántos Glifos tienes a la vista

## El mazo con el que empiezas (lo puedes cambiar en el juego, en "Cambiar mazo").
## Se baraja al empezar la pelea. Al lanzar un Glifo va al fondo del mazo.
const MAZO_INICIAL := [
	"rayo", "rayo", "escudo", "curar",
	"acelerar", "aturdir", "contraataque", "remate",
]

## Reglas para armar el mazo.
const MAZO_REGLAS := {
	"tamano": 8,                   # cuántas cartas lleva el mazo
	"copias_max": 2,               # cuántas veces se puede repetir un Glifo
	"unicos": ["remate", "escudo", "contraataque"],   # Glifos que solo se pueden llevar una vez (los más fuertes)
}

## En qué orden salen los Glifos en la pantalla de armar el mazo.
const GLIFOS_ORDEN := [
	"rayo", "escudo", "curar",
	"acelerar", "aturdir", "contraataque",
	"drenar", "sobrecarga", "debilitar",
	"quebrar", "canalizar", "remate",
]


## ------------------------------------------------------------- TUS GLIFOS --
const GLIFOS := {
	"rayo": {
		"nombre": "Rayo", "costo": 3,
		"dano": 45,
	},
	"escudo": {
		"nombre": "Escudo", "costo": 2,
		"duracion": 4.0,           # bloquea TODO el daño y los aturdimientos este tiempo
	},
	"curar": {
		"nombre": "Curar", "costo": 3,
		"porcentaje": 0.15,        # 0.15 = recupera 15% de la vida máxima
	},
	"acelerar": {
		"nombre": "Acelerar", "costo": 2,
		"duracion": 6.0,
		"mult": 1.7,               # 1.7 = ataca y se mueve 70% más rápido
	},
	"aturdir": {
		"nombre": "Aturdir", "costo": 4,
		"duracion": 3.0,           # el rival no hace nada y no puede esquivar
	},
	"contraataque": {
		"nombre": "Contraataque", "costo": 3,
		"duracion": 4.0,           # tiempo que espera el próximo golpe o Glifo enemigo
		"devuelve_mult": 1.5,      # devuelve el daño multiplicado por esto
		"tambaleo": 0.8,           # y deja al atacante aturdido este tiempo
	},
	"drenar": {
		"nombre": "Drenar", "costo": 3,
		"dano": 30,
		"cura_mult": 1.0,          # Voltrion se cura el daño hecho multiplicado por esto
	},
	"sobrecarga": {
		"nombre": "Sobrecarga", "costo": 3,
		"especial": 100.0,         # cuánto sube la barra de Especial (la barra llega a 100)
	},
	"debilitar": {
		"nombre": "Debilitar", "costo": 3,
		"duracion": 6.0,
		"mult": 0.5,               # 0.5 = el rival hace la mitad de daño (golpes y Glifos)
	},
	"quebrar": {
		"nombre": "Quebrar", "costo": 2,
		"duracion": 6.0,           # le quita Escudo y Acelerar, y este tiempo no puede curarse ni protegerse
	},
	"canalizar": {
		"nombre": "Canalizar", "costo": 1,
		"duracion": 6.0,
		"mult": 1.75,              # 1.75 = la energía se recarga un 75% más rápido
	},
	"remate": {
		"nombre": "Remate", "costo": 7,
		"dano": 120,
		"mult_si_debil": 2.0,      # daño x2 si el rival está aturdido o con poca vida
		"vida_debil": 0.30,        # "poca vida" = por debajo de 30%
	},
}


## --------------------------------------------------- VOLTRION (tu Kódex) ---
const VOLTRION := {
	"nombre": "Voltrion",
	"vida": 1000,
	"dano_min": 10, "dano_max": 14,          # golpe normal
	"ataque_cada_min": 1.5, "ataque_cada_max": 2.1,   # pausa entre ataques
	"critico_prob": 0.12, "critico_mult": 1.6,
	"esquiva_prob": 0.12,                    # 0.12 = esquiva 12% de los golpes
	"velocidad": 330.0,                      # qué tan rápido se mueve
	"especial_nombre": "Tormenta de Cuchillas",
	"especial_dano": 60,
	"especial_carga": 0.9,                   # tiempo que tarda en soltarlo (se puede cortar con Aturdir)
	"especial_por_seg": 2.5,                 # la barra de Especial llega a 100
	"especial_por_golpe": 11.0,              # lo que sube al pegar
	"especial_por_recibir": 6.0,             # lo que sube al recibir un golpe
	"especial_tras_corte": 30.0,             # con cuánto se queda la barra si le cortan el Especial
}


## ---------------------------------------------- PANTORMA (Kódex rival 1) ---
const PANTORMA := {
	"nombre": "Pantorma",
	"vida": 1000,
	"dano_min": 21, "dano_max": 29,
	"ataque_cada_min": 0.9, "ataque_cada_max": 1.3,
	"critico_prob": 0.15, "critico_mult": 1.6,
	"esquiva_prob": 0.20,
	"velocidad": 390.0,
	"especial_nombre": "Zarpazo Sombra",
	"especial_dano": 125,
	"especial_carga": 0.9,
	"especial_por_seg": 2.5,
	"especial_por_golpe": 11.0,
	"especial_por_recibir": 6.0,
	"especial_tras_corte": 30.0,
}


## ------------------------------------- EL CRUZANTE DE PANTORMA ------------
## Cada rival tiene su Cruzante. Lanza un Glifo cada cierto tiempo. Antes de
## lanzarlo aparece un aviso en pantalla para que puedas reaccionar.
const CRUZANTE_PANTORMA := {
	"primera_espera": 5.0,         # cuándo lanza su primer Glifo
	"espera_min": 6.5,             # después lanza uno cada 6.5 a 8.5 segundos
	"espera_max": 8.5,
	"aviso": 1.0,                  # segundos de aviso antes de cada Glifo
	"aviso_remate": 1.5,           # el Remate avisa un poco antes
	"curar_solo_bajo": 0.80,       # solo se cura si tiene menos de 80% de vida
	"mazo": ["rayo", "escudo", "acelerar", "rayo", "curar", "aturdir", "remate"],
	# Fuerza de SUS Glifos (pueden ser distintos a los tuyos):
	"glifos": {
		"rayo": {"dano": 85},
		"escudo": {"duracion": 3.0},
		"curar": {"porcentaje": 0.15},
		"acelerar": {"duracion": 5.0, "mult": 1.6},
		"aturdir": {"duracion": 2.0},
		"remate": {"dano": 170, "mult_si_debil": 1.0, "vida_debil": 0.30},
	},
}


## ------------------------------------------- RIVAL 2 (Kódex provisional) ---
## Pelea al revés que Pantorma: lento, resistente, pega poco pero fuerte.
## Contra Pantorma sirve defenderse; contra este, su Cruzante te rompe la defensa.
## El nombre y el dibujo son provisionales hasta tener el Kódex del anime.
const RIVAL2 := {
	"nombre": "Rival 2",
	"vida": 1400,
	"dano_min": 30, "dano_max": 41,
	"ataque_cada_min": 1.8, "ataque_cada_max": 2.4,
	"critico_prob": 0.10, "critico_mult": 1.5,
	"esquiva_prob": 0.0,                     # no esquiva nunca
	"velocidad": 250.0,
	"especial_nombre": "Golpe Sísmico",
	"especial_dano": 150,
	"especial_carga": 1.4,                   # carga lenta: fácil de cortar con Aturdir
	"especial_por_seg": 2.0,
	"especial_por_golpe": 14.0,
	"especial_por_recibir": 4.0,
	"especial_tras_corte": 30.0,
}

## Su Cruzante lo protege (Escudo, Curar) y rompe tu defensa (Quebrar).
const CRUZANTE_RIVAL2 := {
	"primera_espera": 5.0,
	"espera_min": 6.5,
	"espera_max": 8.5,
	"aviso": 1.0,
	"aviso_remate": 1.5,
	"curar_solo_bajo": 0.85,
	"mazo": ["escudo", "quebrar", "curar", "rayo", "quebrar", "remate"],
	"glifos": {
		"rayo": {"dano": 70},
		"escudo": {"duracion": 3.5},
		"curar": {"porcentaje": 0.10},
		"quebrar": {"duracion": 4.5},          # este tiempo no puedes usar Escudo, Curar ni Contraataque
		"remate": {"dano": 150, "mult_si_debil": 1.0, "vida_debil": 0.30},
	},
}


## ---------------------------------------------------------- LOS RIVALES ----
## Para añadir un rival: sus números de Kódex, los de su Cruzante y una línea aquí.
const RIVALES := {
	"pantorma": {
		"estilo": "Rápida y esquiva",
		"kodex": PANTORMA,
		"cruzante": CRUZANTE_PANTORMA,
	},
	"rival2": {
		"estilo": "Resistente. Rompe tu defensa",
		"kodex": RIVAL2,
		"cruzante": CRUZANTE_RIVAL2,
	},
}
const RIVALES_ORDEN := ["pantorma", "rival2"]


## ---------------------------------------------------------- DIFICULTAD -----
## Cada nivel multiplica tres cosas del rival:
##   dano   -> cuánto pega (golpes, Especial y Glifos). 1.2 = 20% más.
##   espera -> cada cuánto lanza Glifos su Cruzante. 0.8 = 20% más seguido.
##   aviso  -> cuánto dura el aviso rojo. 0.7 = 30% menos tiempo para reaccionar.
## "Fácil" deja todo en 1.0: es la pelea original.
const DIFICULTAD := {
	"facil": {"nombre": "Fácil", "dano": 1.0, "espera": 1.0, "aviso": 1.0},
	"normal": {"nombre": "Normal", "dano": 1.4, "espera": 0.8, "aviso": 0.8},
	"dificil": {"nombre": "Difícil", "dano": 1.7, "espera": 0.65, "aviso": 0.65},
}
const DIFICULTAD_ORDEN := ["facil", "normal", "dificil"]
