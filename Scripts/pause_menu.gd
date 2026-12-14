extends CanvasLayer

@onready var label_escena: Label = $LabelAct
@onready var button_exit: Button = $VBoxContainer/Exit
@onready var button_reanudar: Button = $VBoxContainer/Continue

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	
	# Asegura que este CanvasLayer esté por encima de otros HUDs
	layer = 100 

	button_reanudar.pressed.connect(_on_boton_reanudar_pressed)
	button_exit.pressed.connect(_on_boton_exit_pressed)

# Usar _input en lugar de _unhandled_input evita que otros controles se "coman" la tecla Escape
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		alternar_pausa()
		# Marca el evento como manejado para que el jugador no lo procese al mismo tiempo
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	# Garantiza que mientras esté pausado, ningún otro script pueda volver a capturar el ratón
	if visible and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func alternar_pausa() -> void:
	var nuevo_estado := not get_tree().paused
	get_tree().paused = nuevo_estado
	visible = nuevo_estado

	if nuevo_estado:
		actualizar_texto_escena()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		# Da foco al primer botón para que también funcione con teclado/mando
		button_reanudar.grab_focus()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_boton_reanudar_pressed() -> void:
	alternar_pausa()

func _on_boton_exit_pressed() -> void:
	get_tree().quit()

func actualizar_texto_escena() -> void:
	var escena_actual = get_tree().current_scene
	if escena_actual and "texto_pausa" in escena_actual:
		label_escena.text = escena_actual.texto_pausa
	else:
		label_escena.text = ""