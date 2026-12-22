extends Control

@onready var info_label = $InfoLabel

func _ready():
	info_label.text = "name: %s  speed: %d" % [GameState.player_name, GameState.speed]

func _process(_delta):
	info_label.text = "name: %s  speed: %d" % [GameState.player_name, GameState.speed]
