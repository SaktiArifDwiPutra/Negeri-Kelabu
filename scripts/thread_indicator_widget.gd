class_name ThreadIndicatorView
extends TextureRect
## Renders the GOAL 20C physical/magical Thread Indicator stage texture with subtle magical glow by tier.

const THREAD_SPRITE_DIR: String = "res://arts/ui/thread_indicator"

static var _texture_cache: Dictionary = {}

var _pulse_time: float = 0.0
var _pulse_intensity: float = 0.0
var _base_tint: Color = Color.WHITE


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pivot_offset = size * 0.5


func _process(delta: float) -> void:
	if not visible or _pulse_intensity <= 0.0:
		return
	_pulse_time += delta * 2.8
	var wave: float = (sin(_pulse_time) + 1.0) * 0.5
	var boost: float = wave * _pulse_intensity
	self_modulate = Color(
		_base_tint.r + boost,
		_base_tint.g + boost * 0.85,
		_base_tint.b + boost * 0.85,
		1.0
	)


func apply_relationship(rel: Dictionary, scale_by_tier: bool = true) -> void:
	if rel.is_empty():
		clear_indicator()
		return
	var thread_key: String = String(rel.get("thread_key", "stranger"))
	var tier: int = int(rel.get("tier", 0))
	texture = _load_thread_texture(thread_key)
	visible = texture != null
	_pulse_time = 0.0

	if scale_by_tier:
		var tier_scale: float = _get_scale_for_tier(tier)
		pivot_offset = size * 0.5
		scale = Vector2(tier_scale, tier_scale)
	else:
		scale = Vector2.ONE

	if tier >= GameState.RelationshipTier.SOULMATE:
		_base_tint = Color(1.04, 0.98, 0.98, 1.0)
		_pulse_intensity = 0.22 if tier == GameState.RelationshipTier.SOULMATE_MAX else 0.14
	elif tier >= GameState.RelationshipTier.MARRIED:
		_base_tint = Color.WHITE
		_pulse_intensity = 0.14
	elif tier >= GameState.RelationshipTier.DATING:
		_base_tint = Color.WHITE
		_pulse_intensity = 0.08
	elif tier >= GameState.RelationshipTier.FRIEND:
		_base_tint = Color.WHITE
		_pulse_intensity = 0.04
	else:
		_base_tint = Color.WHITE
		_pulse_intensity = 0.0
	self_modulate = _base_tint


func clear_indicator() -> void:
	visible = false
	texture = null
	_pulse_intensity = 0.0
	self_modulate = Color.WHITE
	scale = Vector2.ONE


static func _load_thread_texture(thread_key: String) -> Texture2D:
	if _texture_cache.has(thread_key):
		return _texture_cache[thread_key] as Texture2D
	var path: String = "%s/%s.png" % [THREAD_SPRITE_DIR, thread_key]
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path) as Texture2D
		_texture_cache[thread_key] = tex
		return tex
	return null


static func _get_scale_for_tier(tier: int) -> float:
	if tier >= GameState.RelationshipTier.SOULMATE_MAX:
		return 1.18
	if tier >= GameState.RelationshipTier.MARRIED:
		return 1.12
	if tier >= GameState.RelationshipTier.BESTFRIEND:
		return 1.06
	return 1.0

