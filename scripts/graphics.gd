class_name GraphicsSetup
extends Node
## Grafika sifati (GameConfig.GFX_*): silliqlash, soya filtri va 3D o'lchami.
## Katta oynada 3D qism kamroq pikselda chiziladi, yozuv va tugmalar esa to'liq aniqlikda qoladi.


func _ready() -> void:
	var vp := get_viewport()
	vp.msaa_3d = GameConfig.GFX_MSAA
	RenderingServer.directional_soft_shadow_filter_set_quality(GameConfig.GFX_SHADOW_QUALITY)
	RenderingServer.environment_glow_set_use_bicubic_upscale(GameConfig.GFX_GLOW_SMOOTH)
	vp.size_changed.connect(_fit_scale)
	_fit_scale()


func _fit_scale() -> void:
	var vp := get_viewport()
	var size := vp.get_visible_rect().size
	var pixels := maxf(size.x * size.y, 1.0)
	vp.scaling_3d_scale = clampf(sqrt(GameConfig.GFX_MAX_3D_PIXELS / pixels), GameConfig.GFX_MIN_3D_SCALE, 1.0)
