class_name ModalDetalleItem
extends PanelContainer

signal equipar_presionado(data: ItemData)
signal usar_presionado(data: ItemData)
signal volver_presionado

@onready var icono_categoria: TextureRect = %IconoCategoria
@onready var icono_tier: TextureRect = %IconoTier
@onready var icono_item: TextureRect = %IconoItem
@onready var icono_nivel: TextureRect = %Nivel
@onready var label_nombre: Label = %LabelNombre
@onready var contenedor_stats: VBoxContainer = %ContenedorStats
@onready var btn_volver: Button = %BtnVolver
@onready var btn_equipar: Button = %BtnEquipar
@onready var btn_usar: Button = %BtnUsar

var _item_actual: ItemData


func _ready() -> void:
	btn_volver.pressed.connect(func(): 
		volver_presionado.emit()
		Sonido.reproducir(Sonido.SFX.CANCELAR)
	)
	btn_equipar.pressed.connect(func(): equipar_presionado.emit(_item_actual))
	btn_usar.pressed.connect(func(): usar_presionado.emit(_item_actual))
	icono_tier.visible = false
	icono_categoria.visible = false

func mostrar_item(data: ItemData, esta_equipado: bool = false, tier_item: int = 1, nivel_item: int = 1) -> void:
	_item_actual = data
	
	var es_municion := data.tipo == ItemData.Tipo.MUNICION
	
	if es_municion:
		var idx := clampi(tier_item - 1, 0, ItemGrilla.TEXTURAS_TIER.size() - 1)
		icono_tier.texture = ItemGrilla.TEXTURAS_TIER[idx]
		icono_tier.show()
		icono_categoria.hide()
	else:
		var tex_cat := data.obtener_icono_categoria()
		icono_categoria.texture = tex_cat
		icono_categoria.visible = tex_cat != null
		icono_tier.hide()
	
	if data.tipo == ItemData.Tipo.ARMA:
		var idx_nivel := clampi(nivel_item - 1, 0, ItemGrilla.TEXTURAS_NIVEL.size() - 1)
		icono_nivel.texture = ItemGrilla.TEXTURAS_NIVEL[idx_nivel]
		icono_nivel.show()
	else:
		icono_nivel.hide()
	
	icono_item.texture = data.texture
	label_nombre.text = data.nombre.to_upper()
	
	for hijo in contenedor_stats.get_children():
		contenedor_stats.remove_child(hijo)
		hijo.queue_free()
	
	# Botón Usar: SOLO visible en la grilla para consumibles que NO sean arma secundaria
	btn_usar.visible = not esta_equipado and data.es_consumible() and not data.arma_secundaria and not data.esta_bloqueado
	btn_usar.text = "Usar"

	# Botón Equipar / Desequipar: visible para armas, ropa, anillos y cualquier consumible
	if esta_equipado:
		btn_equipar.visible = true
		btn_equipar.text = "Desequipar"
	elif data.se_puede_equipar():
		btn_equipar.visible = not data.esta_bloqueado
		btn_equipar.text = "Equipar"
	else:
		btn_equipar.visible = false
	
	_construir_contenido(data)
	show()

func _construir_contenido(data: ItemData) -> void:
	match data.tipo:
		ItemData.Tipo.ARMA:
			_agregar_stats_arma(data)
		ItemData.Tipo.CONSUMIBLE:
			_agregar_stats_consumible(data)
		_:
			_agregar_stats_equipable_o_general(data)


func _agregar_stats_consumible(data: ItemData) -> void:
	var lineas: Array[String] = []
	var tiempo_str := _formatear_tiempo(data.duracion_efecto) if data.duracion_efecto > 0.0 else ""

	if data.cura_instantanea != 0:
		lineas.append("CURACIÓN +%d HP" % data.cura_instantanea)
	
	if data.regen_por_segundo != 0:
		var sufijo := " (%s)" % tiempo_str if tiempo_str != "" else ""
		lineas.append("REGENERACIÓN %+d HP/S%s" % [data.regen_por_segundo, sufijo])
	
	if data.efecto_especial != "":
		var agregar_tiempo := tiempo_str != "" and (data.categoria_icono == ItemData.CategoriaIcono.CONSUMIBLE_HABILIDAD or data.regen_por_segundo == 0)
		var sufijo := " (%s)" % tiempo_str if agregar_tiempo else ""
		lineas.append("%s%s" % [data.efecto_especial.to_upper(), sufijo])
	elif tiempo_str != "" and data.regen_por_segundo == 0:
		lineas.append("DURACIÓN: %s" % tiempo_str)

	if lineas.is_empty() and data.categoria_icono == ItemData.CategoriaIcono.CONSUMIBLE_HABILIDAD:
		if data.efecto_especial_arma != "":
			lineas.append(data.efecto_especial_arma.to_upper())
		if data.alcance > 0.0:
			lineas.append("ALCANCE: %s M" % _num(data.alcance))

	for texto in lineas:
		_crear_label_linea(texto)


func _agregar_stats_arma(data: ItemData) -> void:
	var fila_superior := HBoxContainer.new()
	
	var lbl_dano := _instanciar_label("DAÑO: %s" % _num(data.dano))
	lbl_dano.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	var lbl_dps := _instanciar_label("DPS: %s" % _num(data.dps))
	lbl_dps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	
	fila_superior.add_child(lbl_dano)
	fila_superior.add_child(lbl_dps)
	contenedor_stats.add_child(fila_superior)
	
	if data.efecto_especial_arma != "":
		_crear_label_linea(data.efecto_especial_arma.to_upper())
	
	if data.alcance > 0.0:
		_crear_label_linea("ALCANCE: %s M" % _num(data.alcance))


func _agregar_stats_equipable_o_general(data: ItemData) -> void:
	var mods := data.obtener_modificadores()
	for stat in mods:
		var nombre_stat: String = EstadisticasPersonaje.NOMBRES[stat].to_upper()
		var fijo: float = mods[stat]["fijo"]
		var pct: float = mods[stat]["pct"]
		if fijo != 0.0:
			_crear_label_linea("%s %s" % [nombre_stat, _signado(fijo)])
		if pct != 0.0:
			_crear_label_linea("%s %s%%" % [nombre_stat, _signado(pct)])
	
	if contenedor_stats.get_child_count() == 0 and data.descripcion != "":
		_crear_label_linea(data.descripcion.to_upper())


func _crear_label_linea(texto: String) -> void:
	var lbl := _instanciar_label(texto)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contenedor_stats.add_child(lbl)


func _instanciar_label(texto: String) -> Label:
	var lbl := Label.new()
	lbl.text = texto
	return lbl


func _formatear_tiempo(segundos_totales: float) -> String:
	var total := int(ceilf(segundos_totales))
	var minutos := floori(total / 60.0)
	var segundos := total % 60
	return "%02d:%02d" % [minutos, segundos]


func _num(valor: float) -> String:
	return ("%.1f" % valor).trim_suffix(".0")


func _signado(valor: float) -> String:
	return ("+" if valor > 0.0 else "") + _num(valor)
