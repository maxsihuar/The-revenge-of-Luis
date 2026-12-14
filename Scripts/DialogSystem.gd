extends CanvasLayer

signal dialogo_iniciado
signal linea_mostrada(indice: int)
signal dialogo_terminado

@onready var contenedor: Control = $ContenedorDialogo
@onready var nombre_hablante: Label = $ContenedorDialogo/Margen/Fila/ColumnaTexto/NombreHablante
@onready var texto_dialogo: RichTextLabel = $ContenedorDialogo/Margen/Fila/ColumnaTexto/TextoDialogo
@onready var indicador: Control = $ContenedorDialogo/Margen/Fila/ColumnaTexto/IndicadorContinuar

@export var velocidad_letras: float = 0.03 # Segundos por carácter
@export var sonido_voz: AudioStreamPlayer # Opcional: blip retro por letra

var _lineas: Array = []
var _indice_actual: int = 0
var _escribiendo: bool = false
var _activo: bool = false
var _bloqueo_anti_rebote: bool = false
var _tween_texto: Tween
var _tiempo_parpadeo: float = 0.0

func _ready() -> void:
	contenedor.visible = false
	indicador.visible = false
	texto_dialogo.bbcode_enabled = true

func _process(delta: float) -> void:
	# Pulso suave cuando el indicador está visible
	if _activo and indicador.visible:
		_tiempo_parpadeo += delta * 5.0
		indicador.modulate.a = 0.45 + abs(sin(_tiempo_parpadeo)) * 0.55

func _input(event: InputEvent) -> void:
	if not _activo or _bloqueo_anti_rebote:
		return
	
	# Detectar ÚNICAMENTE la tecla E (ignorando repetición al dejarla presionada)
	var es_tecla_e = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E
	
	if es_tecla_e:
		get_viewport().set_input_as_handled()
		if _escribiendo:
			# Completa la frase al instante y activa la protección
			_completar_linea_instantaneo()
		else:
			# Pasa a la siguiente frase o cierra si es la última
			_siguiente_linea()

# Función principal para iniciar una conversación
func iniciar_dialogo(lineas: Array) -> void:
	if lineas.is_empty():
		return
	
	_lineas = lineas
	_indice_actual = 0
	_activo = true
	contenedor.visible = true
	dialogo_iniciado.emit()
	_mostrar_linea_actual()

func _mostrar_linea_actual() -> void:
	var datos = _lineas[_indice_actual]
	
	# Configura hablante
	nombre_hablante.text = datos.get("nombre", "")
	nombre_hablante.visible = nombre_hablante.text != ""
	
	# Prepara animación de máquina de escribir
	texto_dialogo.text = datos.get("texto", "")
	texto_dialogo.visible_ratio = 0.0
	indicador.visible = false
	_escribiendo = true
	
	var total_caracteres = texto_dialogo.get_total_character_count()
	var duracion = max(total_caracteres * velocidad_letras, 0.1)
	
	if _tween_texto:
		_tween_texto.kill()
	
	_tween_texto = create_tween()
	_tween_texto.tween_property(texto_dialogo, "visible_ratio", 1.0, duracion)
	_tween_texto.finished.connect(_al_terminar_escritura)
	
	linea_mostrada.emit(_indice_actual)

func _completar_linea_instantaneo() -> void:
	if _tween_texto:
		_tween_texto.kill()
	texto_dialogo.visible_ratio = 1.0
	_al_terminar_escritura()
	_activar_anti_rebote()

func _al_terminar_escritura() -> void:
	_escribiendo = false
	_tiempo_parpadeo = 0.0
	indicador.visible = true
	
	if indicador is Label:
		var es_ultima = (_indice_actual >= _lineas.size() - 1)
		indicador.text = "[E] Cerrar" if es_ultima else "[E] Continuar ▼"

func _activar_anti_rebote() -> void:
	# Evita que presionar E dos veces rápido salte la siguiente línea sin leerla
	_bloqueo_anti_rebote = true
	await get_tree().create_timer(0.15).timeout
	_bloqueo_anti_rebote = false

func _siguiente_linea() -> void:
	_indice_actual += 1
	if _indice_actual < _lineas.size():
		_mostrar_linea_actual()
	else:
		cerrar_dialogo()

func cerrar_dialogo() -> void:
	if _tween_texto:
		_tween_texto.kill()
	_activo = false
	_escribiendo = false
	contenedor.visible = false
	dialogo_terminado.emit()
