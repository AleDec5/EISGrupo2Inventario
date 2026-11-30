extends Control

@export var contenedor_tooltip: VBoxContainer
@export var panel_tooltip: PanelContainer
@export var escena_inventario: Control
@export var escena_modal_detalle: PackedScene

var grilla_inventario = null
var gestor_equipamiento = null

# --- Variables para el Umbral de Arrastre ---
var _click_inicial_pos: Vector2 = Vector2.ZERO
var _item_potencial: Node = null
var _slot_potencial: SlotEquipamiento = null
var _esta_arrastrando: bool = false
const UMBRAL_ARRASTRE: float = 5.0

# --- Modal de Detalle ---
var _modal_detalle: ModalDetalleItem = null
var _item_info_actual: Node = null
var _slot_info_actual: SlotEquipamiento = null


func _ready() -> void:
	panel_tooltip.top_level = true
	panel_tooltip.z_index = 100
	panel_tooltip.hide()
	_crear_modal_detalle()
	
	grilla_inventario = escena_inventario.find_child("Grilla", true, false)
	if grilla_inventario == null:
		print("ERROR CRÍTICO: No se encontró 'Grilla' dentro de la escena")
	
	gestor_equipamiento = get_tree().get_first_node_in_group("gestor_equipamiento")

func _input(event: InputEvent) -> void:
	var item_agarrado = get_tree().get_first_node_in_group("item_agarrado")

	if event is InputEventMouseButton and gestor_equipamiento != null and gestor_equipamiento.mouse_sobre_debug():
		return

	# --- 0. CLIC DERECHO: ABRIR EL MENÚ DEL ITEM ---
	# --- 0. CLIC DERECHO: EQUIPAR O DESEQUIPAR DIRECTAMENTE ---
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		ocultar_info()
		ocultar_tooltip()
		if item_agarrado == null:
			var slot = _slot_bajo_el_mouse()
			if slot != null and not slot.esta_vacio():
				gestor_equipamiento.desequipar(slot)
			elif _mouse_esta_sobre(grilla_inventario):
				var item = grilla_inventario.obtener_item_bajo_el_mouse()
				if item != null and item.data != null and not item.data.esta_bloqueado and item.data.se_puede_equipar():
					if item.data.es_consumible() and not item.data.arma_secundaria:
						gestor_equipamiento.poner_en_atajo(item)
					else:
						gestor_equipamiento.equipar(item)
		return

	# --- 1. CLIC IZQUIERDO (PRESIONAR O SOLTAR) ---
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		
		if event.pressed:
			if item_agarrado != null:
				_soltar_item_agarrado(item_agarrado)
				return

			if _mouse_sobre_info():
				return
			ocultar_info()
			if not _mouse_esta_sobre(panel_tooltip):
				ocultar_tooltip()
			
			if item_agarrado == null and _mouse_esta_sobre(grilla_inventario) and not _mouse_sobre_tooltip():
				_click_inicial_pos = event.position
				_item_potencial = grilla_inventario.obtener_item_bajo_el_mouse()
				_esta_arrastrando = false

			var slot = _slot_bajo_el_mouse()
			if item_agarrado == null and slot != null and not slot.esta_vacio() and not _mouse_sobre_tooltip():
				_click_inicial_pos = event.position
				_slot_potencial = slot
				_esta_arrastrando = false
				
		else:
			if _esta_arrastrando and item_agarrado != null:
				_soltar_item_agarrado(item_agarrado)
			elif not _esta_arrastrando and _item_potencial != null:
				mostrar_info(_item_potencial)
			elif not _esta_arrastrando and _slot_potencial != null:
				mostrar_info(_slot_potencial.item, _slot_potencial)
			
			_item_potencial = null
			_slot_potencial = null
			_esta_arrastrando = false

	# --- 2. MOVER EL MOUSE (DETECTAR ARRASTRE MANTENIDO) ---
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if not _esta_arrastrando and _item_potencial != null:
			if event.position.distance_to(_click_inicial_pos) > UMBRAL_ARRASTRE:
				if _item_potencial.data and not _item_potencial.data.esta_bloqueado:
					_esta_arrastrando = true
					ocultar_tooltip()
					ocultar_info()
					grilla_inventario.agarrar_item(_item_potencial)
				else:
					_item_potencial = null
		elif not _esta_arrastrando and _slot_potencial != null:
			# Ignora los slots de atajo (consumibles) para que nunca inicien arrastre y solo abran el modal
			if not _slot_potencial.es_atajo() and _slot_potencial.item != null and event.position.distance_to(_click_inicial_pos) > UMBRAL_ARRASTRE:
				_esta_arrastrando = true
				ocultar_tooltip()
				ocultar_info()
				gestor_equipamiento.agarrar_de_slot(_slot_potencial)

# --- FUNCIONES AUXILIARES ---

func _mouse_esta_sobre(nodo_control: Control) -> bool:
	if nodo_control == null:
		return false
	return nodo_control.get_global_rect().has_point(get_global_mouse_position())

func _mouse_sobre_tooltip() -> bool:
	return panel_tooltip.visible and _mouse_esta_sobre(panel_tooltip)

func _mouse_sobre_info() -> bool:
	return _modal_detalle != null and _modal_detalle.visible and _mouse_esta_sobre(_modal_detalle)

func _slot_bajo_el_mouse() -> SlotEquipamiento:
	if gestor_equipamiento == null:
		return null
	return gestor_equipamiento.obtener_slot_bajo_el_mouse()

func _soltar_item_agarrado(item: Node) -> void:
	var slot = _slot_bajo_el_mouse()
	if slot != null:
		gestor_equipamiento.soltar_en_slot(slot, item)
	else:
		grilla_inventario._soltar_item(item)

func _opcion_habilitada(opcion: String, origen: Node) -> bool:
	if gestor_equipamiento == null:
		return not (opcion in ["Equipar", "Poner en atajo", "Desequipar", "Quitar atajo"])
	match opcion:
		"Equipar":
			return gestor_equipamiento.puede_equipar(origen)
		"Poner en atajo":
			if gestor_equipamiento.has_method("puede_poner_en_atajo"):
				return gestor_equipamiento.puede_poner_en_atajo(origen)
			elif gestor_equipamiento.has_method("puede_equipar"):
				return gestor_equipamiento.puede_equipar(origen)
		"Desequipar":
			return gestor_equipamiento.puede_desequipar(origen)
	return true

func mostrar_tooltip(item: Node) -> void:
	if not item or not item.data:
		return
		
	for child in contenedor_tooltip.get_children():
		contenedor_tooltip.remove_child(child)
		child.queue_free()

	var header_hbox = HBoxContainer.new()
	var icon_rect = TextureRect.new()
	icon_rect.texture = item.data.texture  
	icon_rect.custom_maximum_size = Vector2(32, 32)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	
	var name_label = Label.new()
	name_label.text = item.data.nombre 
	
	header_hbox.add_child(icon_rect)
	header_hbox.add_child(name_label)
	contenedor_tooltip.add_child(header_hbox)
	
	if "opciones_descripcion" in item.data:
		for option_text in item.obtener_opciones():
			var opt_button = Button.new()
			opt_button.text = str(option_text)
			opt_button.disabled = not _opcion_habilitada(str(option_text), item)
			opt_button.pressed.connect(_on_opcion_elegida.bind(option_text, item))
			contenedor_tooltip.add_child(opt_button)
	
	panel_tooltip.show()
	panel_tooltip.reset_size()
	var limite = (get_viewport_rect().size - panel_tooltip.size).max(Vector2.ZERO)
	panel_tooltip.global_position = get_global_mouse_position().clamp(Vector2.ZERO, limite)

func ocultar_tooltip() -> void:
	panel_tooltip.hide()

func _on_opcion_elegida(opcion: String, item: Node) -> void:
	ocultar_tooltip()
	if not is_instance_valid(item):
		return
	match opcion:
		"Agarrar uno":
			grilla_inventario.agarrar_uno(item)
		"Dividir a la mitad":
			grilla_inventario.dividir_a_la_mitad(item)
		"Mover":
			if not item.data.esta_bloqueado:
				grilla_inventario.agarrar_item(item)
		"Consumir":
			grilla_inventario.consumir_item(item)
		"Equipar":
			gestor_equipamiento.equipar(item)
		"Poner en atajo":
			gestor_equipamiento.poner_en_atajo(item)
		"Desequipar", "Quitar atajo":
			gestor_equipamiento.desequipar(item)
		_:
			print("Opción sin implementar: ", opcion)


# --- MODAL DE DETALLE (CLIC IZQUIERDO) ---

func _crear_modal_detalle() -> void:
	if escena_modal_detalle == null:
		push_error("Falta asignar 'escena_modal_detalle' en el Inspector de Menu.")
		return
	_modal_detalle = escena_modal_detalle.instantiate() as ModalDetalleItem
	_modal_detalle.z_index = 100
	_modal_detalle.volver_presionado.connect(ocultar_info)
	_modal_detalle.equipar_presionado.connect(_on_modal_accion_presionada)
	_modal_detalle.usar_presionado.connect(_on_modal_usar_presionado)
	_modal_detalle.hide()
	$CanvasLayer.add_child(_modal_detalle)

func mostrar_info(item: Node, slot_origen: SlotEquipamiento = null) -> void:
	var data: ItemData = item.data if item != null else (slot_origen.data if slot_origen != null else null)
	if _modal_detalle == null or data == null:
		return

	_item_info_actual = item
	_slot_info_actual = slot_origen

	if grilla_inventario != null and slot_origen == null and item != null:
		grilla_inventario.item_seleccionado = item

	var esta_equipado := slot_origen != null
	var tier_item: int = item.tier if item != null else data.tier
	var nivel_item: int = item.nivel if item != null else data.nivel
	_modal_detalle.mostrar_item(data, esta_equipado, tier_item, nivel_item)
	Sonido.reproducir(Sonido.SFX.CLICK_1)

	# Validar si el botón de acción debe estar habilitado
	if esta_equipado:
		_modal_detalle.btn_equipar.disabled = not _opcion_habilitada("Desequipar", slot_origen)
	elif data.se_puede_equipar():
		if data.es_consumible() and not data.arma_secundaria:
			_modal_detalle.btn_equipar.disabled = not _opcion_habilitada("Poner en atajo", item)
		else:
			_modal_detalle.btn_equipar.disabled = not _opcion_habilitada("Equipar", item)
	else:
		_modal_detalle.btn_equipar.disabled = false

	_modal_detalle.reset_size()
	var limite = (get_viewport_rect().size - _modal_detalle.size).max(Vector2.ZERO)
	_modal_detalle.global_position = (get_global_mouse_position() + Vector2(16, 16)).clamp(Vector2.ZERO, limite)


func _on_modal_accion_presionada(data: ItemData) -> void:
	var item := _item_info_actual
	var slot := _slot_info_actual
	ocultar_info()

	if slot != null and is_instance_valid(slot):
		gestor_equipamiento.desequipar(slot)
	elif item != null and is_instance_valid(item) and data.se_puede_equipar():
		if data.es_consumible() and not data.arma_secundaria:
			gestor_equipamiento.poner_en_atajo(item)
		else:
			gestor_equipamiento.equipar(item)


func _on_modal_usar_presionado(_data: ItemData) -> void:
	var item := _item_info_actual
	ocultar_info()

	if item != null and is_instance_valid(item):
		grilla_inventario.consumir_item(item)

func ocultar_info() -> void:
	if _modal_detalle != null:
		_modal_detalle.hide()
	_item_info_actual = null
	_slot_info_actual = null
	if grilla_inventario != null:
		grilla_inventario.item_seleccionado = null
