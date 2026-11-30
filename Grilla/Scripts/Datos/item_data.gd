class_name ItemData
extends Resource

enum Tipo { NINGUNO, ARMA, CALZADO, PANTALON, TORSO, SOMBRERO, CONSUMIBLE, EQUIPABLE, MUNICION = 9 }
enum CategoriaIcono { NINGUNA, ARMA_DISTANCIA, ARMA_MELEE, CONSUMIBLE_HABILIDAD, CONSUMIBLE_SANACION,CONSUMIBLE_CREACION,ARMADURA }
enum TierColor { VERDE = 1, CIAN = 2, VIOLETA = 3, NARANJA = 4 }

const ICONOS_CATEGORIA: Dictionary = {
	CategoriaIcono.NINGUNA: null,
	CategoriaIcono.ARMA_DISTANCIA: preload("res://Assets/Items/Iconos/consumibles/arma_rango.tres"),
	CategoriaIcono.ARMA_MELEE: preload("res://Assets/Items/Iconos/consumibles/arma_mele.tres"),
	CategoriaIcono.CONSUMIBLE_HABILIDAD: preload("res://Assets/Items/Iconos/consumibles/consumible_habilidad.tres"),
	CategoriaIcono.CONSUMIBLE_SANACION: preload("res://Assets/Items/Iconos/consumibles/consumible_sanacion.tres"),
	CategoriaIcono.CONSUMIBLE_CREACION: preload("res://Assets/Items/Iconos/consumibles/consumible_creacion.tres"),
	CategoriaIcono.ARMADURA: preload("res://Assets/Items/Iconos/consumibles/indumentaria.tres"),
}

const LIMITE_MAXIMO: int = 64
const NIVEL_MAXIMO: int = 4
const TIER_MAXIMO: int = 4
const NOMBRES_TIPO: Dictionary = {
	Tipo.NINGUNO: "General",
	Tipo.ARMA: "Arma",
	Tipo.CALZADO: "Calzado",
	Tipo.PANTALON: "Pantalón",
	Tipo.TORSO: "Prenda de torso",
	Tipo.SOMBRERO: "Sombrero",
	Tipo.CONSUMIBLE: "Consumible",
	Tipo.EQUIPABLE: "Equipable",
	Tipo.MUNICION: "Munición",
}


@export var nombre: String
@export_multiline var descripcion: String
@export var tipo: Tipo = Tipo.NINGUNO
#recien vi que estaba "categoria_icono" lo hice por subcateogia.
@export var categoria_icono: CategoriaIcono = CategoriaIcono.NINGUNA
@export var dimensiones: Vector2i = Vector2i(1, 1)
@export var texture: Texture2D
@export var textura_personaje: Texture2D #agrego esta textura para obtener cual aplicar al personaje
##Tier es para los consumibles
@export_range(1, 4) var tier: int = 1
##Nivel es para las armas
@export_range(1, 4) var nivel: int = 1
@export var stackeable: bool = false
@export_enum("8:8", "16:16", "32:32", "64:64") var cantidad_maxima: int = 16:
	set(valor):
		cantidad_maxima = clampi(valor, 1, LIMITE_MAXIMO)
@export var cantidad_inicial: int = 1
@export var opciones_descripcion: Array[String] = [] # Agregado para el Tooltip
@export var esta_bloqueado: bool = false # Agregado para validar interacciones

@export_group("Modificadores fijos")
@export var mod_hp: float = 0.0
@export var mod_velocidad: float = 0.0
@export var mod_fuerza: float = 0.0
@export var mod_resistencia: float = 0.0
@export var mod_defensa: float = 0.0
@export var mod_rango_deteccion: float = 0.0

@export_group("Modificadores porcentuales (%)")
@export var pct_hp: float = 0.0
@export var pct_velocidad: float = 0.0
@export var pct_fuerza: float = 0.0
@export var pct_resistencia: float = 0.0
@export var pct_defensa: float = 0.0
@export var pct_rango_deteccion: float = 0.0

@export_group("Armas y munición")
@export var arma_secundaria: bool = false
@export var dano: float = 0.0
@export var dps: float = 0.0
@export var disparos_por_segundo: float = 0.0
@export var alcance: float = 0.0
@export var capacidad_cargador: int = 0
@export var calibre: String = ""
@export var tiempo_recarga: float = 0.0
@export var textura_unidad: Texture2D
@export var efecto_especial_arma: String = ""

@export_group("Efecto al consumir")
@export var cura_instantanea: int = 0
@export var regen_por_segundo: int = 0
@export var duracion_efecto: float = 0.0
@export var efecto_especial: String = ""
@export_group("")

#aca cuando tengamos definido que van a tener los items
#digo, por ejemplo el RE que las armas tienen equipar, combinar etc
#definir que cosas va a tener cada items, y agregarlo en las
#"opciones_descripcion" y que traiga -> los consumibles "usar" "mover" "combinar"
# voy a modificar solo el naranja para probar


func es_consumible() -> bool:
	return tipo == Tipo.CONSUMIBLE


func es_municion() -> bool:
	return tipo == Tipo.MUNICION


func es_arma_recargable() -> bool:
	return tipo == Tipo.ARMA and capacidad_cargador > 0


func acepta_municion(otra: ItemData) -> bool:
	return otra != null and otra.es_municion() and calibre != "" and calibre.nocasecmp_to(otra.calibre) == 0


func se_puede_equipar() -> bool:
	return tipo != Tipo.NINGUNO and tipo != Tipo.MUNICION


func nombre_tipo() -> String:
	return NOMBRES_TIPO.get(tipo, "General")


func es_mismo(otro: ItemData) -> bool:
	return otro != null and (self == otro or (nombre != "" and nombre == otro.nombre))
	
func obtener_icono_categoria() -> Texture2D:
	return ICONOS_CATEGORIA.get(categoria_icono, null)

func obtener_modificadores() -> Dictionary:
	var fijos: Dictionary = {
		EstadisticasPersonaje.Stat.HP: mod_hp,
		EstadisticasPersonaje.Stat.VELOCIDAD: mod_velocidad,
		EstadisticasPersonaje.Stat.FUERZA: mod_fuerza,
		EstadisticasPersonaje.Stat.RESISTENCIA: mod_resistencia,
		EstadisticasPersonaje.Stat.DEFENSA: mod_defensa,
		EstadisticasPersonaje.Stat.RANGO_DETECCION: mod_rango_deteccion,
	}
	var porcentajes: Dictionary = {
		EstadisticasPersonaje.Stat.HP: pct_hp,
		EstadisticasPersonaje.Stat.VELOCIDAD: pct_velocidad,
		EstadisticasPersonaje.Stat.FUERZA: pct_fuerza,
		EstadisticasPersonaje.Stat.RESISTENCIA: pct_resistencia,
		EstadisticasPersonaje.Stat.DEFENSA: pct_defensa,
		EstadisticasPersonaje.Stat.RANGO_DETECCION: pct_rango_deteccion,
	}
	var modificadores: Dictionary = {}
	for stat in fijos:
		if fijos[stat] != 0.0 or porcentajes[stat] != 0.0:
			modificadores[stat] = {"fijo": fijos[stat], "pct": porcentajes[stat]}
	return modificadores
