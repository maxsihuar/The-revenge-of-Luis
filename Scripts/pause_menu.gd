extends CanvasLayer

# --- Menú Principal ---
@onready var menu_principal: VBoxContainer = $VBoxContainer
@onready var label_escena: Label = $LabelAct
@onready var btn_reanudar: Button = $VBoxContainer/Continue
@onready var btn_settings: Button = $VBoxContainer/Settings
@onready var btn_exit: Button = $VBoxContainer/Exit

# --- Menú Configuraciones ---
@onready var menu_settings: VBoxContainer = $SettingsContainer
@onready var slider_master: HSlider = $SettingsContainer/SliderMaster
@onready var slider_music: HSlider = $SettingsContainer/SliderMusic
@onready var slider_sfx: HSlider = $SettingsContainer/SliderSFX
@onready var option_fps: OptionButton = $SettingsContainer/OptionFPS
@onready var check_fullscreen: CheckButton = $SettingsContainer/CheckFullscreen
@onready var btn_controls: Button = $SettingsContainer/BtnControls
@onready var btn_settings_back: Button = $SettingsContainer/Back

# --- Menú Controles (Remapeo estilo Isaac) ---
@onready var menu_controls: VBoxContainer = $ControlsContainer
@onready var label_info_controles: Label = $ControlsContainer/LabelInfo
@onready var btn_reset_controls: Button = $ControlsContainer/BtnResetControls
@onready var btn_controls_back: Button = $ControlsContainer/BtnControlsBack

# Diccionario que vincula el nombre de la acción en InputMap con su botón y etiqueta
@onready var botones_acciones: Dictionary = {
	"move_up": [$ControlsContainer/BtnMoveUp, "Mover Arriba"],
	"move_down": [$ControlsContainer/BtnMoveDown, "Mover Abajo"],
	"move_left": [$ControlsContainer/BtnMoveLeft, "Mover Izquierda"],
	"move_right": [$ControlsContainer/BtnMoveRight, "Mover Derecha"],
	"shoot_up": [$ControlsContainer/BtnShootUp, "Disparar Arriba"],
	"shoot_down": [$ControlsContainer/BtnShootDown, "Disparar Abajo"],
	"shoot_left": [$ControlsContainer/BtnShootLeft, "Disparar Izquierda"],
	"shoot_right": [$ControlsContainer/BtnShootRight, "Disparar Derecha"]
}

const OPCIONES_FPS := [30, 60, 120, 144, 0] # 0 = Sin límite
var accion_esperando_tecla: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	visible = false
	
	# Oculta el mouse permanentemente al ser un juego estilo Isaac
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Conexiones Menú Principal
	btn_reanudar.pressed.connect(alternar_pausa)
	btn_settings.pressed.connect(_abrir_settings)
	btn_exit.pressed.connect(get_tree().quit)

	# Conexiones Configuraciones
	btn_settings_back.pressed.connect(_abrir_principal)
	btn_controls.pressed.connect(_abrir_controles)
	slider_master.value_changed.connect(func(v): _cambiar_volumen("Master", v))
	slider_music.value_changed.connect(func(v): _cambiar_volumen("Music", v))
	slider_sfx.value_changed.connect(func(v): _cambiar_volumen("SFX", v))
	option_fps.item_selected.connect(_on_fps_selected)
	check_fullscreen.toggled.connect(_on_fullscreen_toggled)

	# Conexiones Controles
	btn_controls_back.pressed.connect(_abrir_settings)
	btn_reset_controls.pressed.connect(_restaurar_controles_defecto)
	for accion in botones_acciones:
		var boton: Button = botones_acciones[accion][0]
		boton.pressed.connect(_iniciar_remapeo.bind(accion))

	_inicializar_opciones_fps()
	_sincronizar_valores_iniciales()
	_actualizar_textos_controles()

func _input(event: InputEvent) -> void:
	# 1. Si estamos esperando que el jugador presione una nueva tecla/botón de mando
	if accion_esperando_tecla != "":
		if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventJoypadButton and event.pressed):
			if event is InputEventKey and event.keycode == KEY_ESCAPE:
				accion_esperando_tecla = ""
				label_info_controles.text = "Asignación cancelada"
				_actualizar_textos_controles()
				get_viewport().set_input_as_handled()
				return

			InputMap.action_erase_events(accion_esperando_tecla)
			InputMap.action_add_event(accion_esperando_tecla, event)
			
			var boton_actual: Button = botones_acciones[accion_esperando_tecla][0]
			accion_esperando_tecla = ""
			label_info_controles.text = "¡Tecla asignada!"
			_actualizar_textos_controles()
			boton_actual.grab_focus()
			get_viewport().set_input_as_handled()
		return

	# 2. Navegación normal con Escape / Start (ui_cancel)
	if event.is_action_pressed("ui_cancel"):
		if visible and menu_controls.visible:
			_abrir_settings()
		elif visible and menu_settings.visible:
			_abrir_principal()
		else:
			alternar_pausa()
		get_viewport().set_input_as_handled()

func alternar_pausa() -> void:
	var nuevo_estado := not get_tree().paused
	get_tree().paused = nuevo_estado
	visible = nuevo_estado

	if nuevo_estado:
		actualizar_texto_escena()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_abrir_principal()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

# --- Navegación entre submenús ---

func _abrir_principal() -> void:
	menu_principal.visible = true
	menu_settings.visible = false
	menu_controls.visible = false
	btn_reanudar.grab_focus()

func _abrir_settings() -> void:
	menu_principal.visible = false
	menu_settings.visible = true
	menu_controls.visible = false
	slider_master.grab_focus()

func _abrir_controles() -> void:
	menu_principal.visible = false
	menu_settings.visible = false
	menu_controls.visible = true
	label_info_controles.text = "Presiona Enter en una acción para cambiarla"
	_actualizar_textos_controles()
	botones_acciones["move_up"][0].grab_focus()

# --- Lógica de Configuraciones ---

func _inicializar_opciones_fps() -> void:
	option_fps.clear()
	option_fps.add_item("30 FPS", 0)
	option_fps.add_item("60 FPS", 1)
	option_fps.add_item("120 FPS", 2)
	option_fps.add_item("144 FPS", 3)
	option_fps.add_item("Sin límite", 4)
	option_fps.selected = 1 # 60 FPS por defecto

func _sincronizar_valores_iniciales() -> void:
	slider_master.value = _obtener_volumen("Master")
	slider_music.value = _obtener_volumen("Music")
	slider_sfx.value = _obtener_volumen("SFX")
	check_fullscreen.button_pressed = (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)

func _cambiar_volumen(nombre_bus: String, valor: float) -> void:
	var idx := AudioServer.get_bus_index(nombre_bus)
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, linear_to_db(valor))
		AudioServer.set_bus_mute(idx, valor <= 0.01)

func _obtener_volumen(nombre_bus: String) -> float:
	var idx := AudioServer.get_bus_index(nombre_bus)
	if idx != -1:
		return db_to_linear(AudioServer.get_bus_volume_db(idx))
	return 1.0

func _on_fps_selected(indice: int) -> void:
	Engine.max_fps = OPCIONES_FPS[indice]

func _on_fullscreen_toggled(activado: bool) -> void:
	if activado:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

# --- Lógica de Remapeo de Controles ---

func _iniciar_remapeo(accion: String) -> void:
	accion_esperando_tecla = accion
	var nombre_bonito: String = botones_acciones[accion][1]
	botones_acciones[accion][0].text = nombre_bonito + ": [ Presiona una tecla... ]"
	label_info_controles.text = "Esperando entrada (Esc para cancelar)..."

func _actualizar_textos_controles() -> void:
	for accion in botones_acciones:
		var boton: Button = botones_acciones[accion][0]
		var nombre_bonito: String = botones_acciones[accion][1]
		var eventos := InputMap.action_get_events(accion)
		var texto_tecla := "Sin asignar"
		
		if eventos.size() > 0:
			texto_tecla = eventos[0].as_text().trim_suffix(" (Physical)")
			texto_tecla = eventos[0].as_text().trim_suffix("- Physical")
		
		boton.text = nombre_bonito + ": " + texto_tecla

func _restaurar_controles_defecto() -> void:
	InputMap.load_from_project_settings()
	_actualizar_textos_controles()
	label_info_controles.text = "Controles restaurados por defecto"

func actualizar_texto_escena() -> void:
	var escena_actual = get_tree().current_scene
	if escena_actual and "texto_pausa" in escena_actual:
		label_escena.text = escena_actual.texto_pausa
	else:
		label_escena.text = ""
