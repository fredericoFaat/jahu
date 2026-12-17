extends Node

## Gerencia o progresso da rota do Jahu pelos 11 pontos históricos em visão lateral 2D.

const STOPS: Array[String] = [
	"Gênova",
	"Alicante",
	"Gibraltar",
	"Las Palmas",
	"Santiago",
	"Fernando de Noronha",
	"Natal",
	"Recife",
	"Salvador",
	"Santos",
	"São Paulo"
]

var current_leg: int = 0
var next_mission_scene: String = ""
var next_mission_label: String = ""


func setup_flight(leg_index: int, mission_after: String = "", mission_label: String = "") -> void:
	current_leg = clampi(leg_index, 0, STOPS.size() - 2)
	next_mission_scene = mission_after
	next_mission_label = mission_label


func get_origin() -> String:
	return STOPS[clampi(current_leg, 0, STOPS.size() - 2)]


func get_destination() -> String:
	return STOPS[clampi(current_leg + 1, 1, STOPS.size() - 1)]


func has_more_legs() -> bool:
	return current_leg + 1 < STOPS.size() - 1
