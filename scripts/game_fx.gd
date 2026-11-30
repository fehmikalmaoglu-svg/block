class_name GameFX
extends CanvasLayer
## 2D efekt katmanı: jöle parçacıkları, şok halkası, parıltı ve serpinti.
## Konumlar ekran (viewport) koordinatıdır; 3D bloğun yeri camera.unproject_position ile bulunur.

const TEX_CHUNK := preload("res://assets/fx/fx_jelly_chunk.png")
const TEX_DROP := preload("res://assets/fx/fx_droplet.png")
const TEX_SPARKLE := preload("res://assets/fx/fx_sparkle.png")
const TEX_RING := preload("res://assets/fx/fx_ring.png")
const TEX_SPRINKLES := preload("res://assets/fx/fx_sprinkles.png")

var _fade: Gradient


func _ready() -> void:
	layer = 2
	_fade = Gradient.new()
	_fade.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	_fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])


## Silinen tek bloğun patlaması.
func block_burst(pos: Vector2, color: Color) -> void:
	_particles(pos, TEX_CHUNK, 4, 5, color, 0.55, 0.95, 380.0, 700.0, 0.75)
	_particles(pos, TEX_DROP, 4, 6, color, 0.9, 1.5, 260.0, 560.0, 0.6)
	_ring(pos, color, 0.55, 0.35)


## Kombo/rekor kutlaması: serpinti ve parıltı yağmuru.
func celebrate(pos: Vector2) -> void:
	var p := _particles(pos, TEX_SPRINKLES, 4, 26, Color.WHITE, 0.6, 1.0, 500.0, 1000.0, 1.1)
	p.spread = 180.0
	var s := _particles(pos, TEX_SPARKLE, 1, 14, Color(1, 0.95, 0.7), 0.6, 1.3, 300.0, 700.0, 0.8)
	s.spread = 180.0
	s.gravity = Vector2(0, 600)


func sparkle(pos: Vector2, color: Color) -> void:
	var s := _particles(pos, TEX_SPARKLE, 1, 3, color.lightened(0.5), 0.8, 1.4, 60.0, 160.0, 0.5)
	s.spread = 180.0
	s.gravity = Vector2.ZERO


func _particles(pos: Vector2, tex: Texture2D, frames: int, amount: int, color: Color,
		smin: float, smax: float, vmin: float, vmax: float, life: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.texture = tex
	if frames > 1:
		var mat := CanvasItemMaterial.new()
		mat.particles_animation = true
		mat.particles_anim_h_frames = frames
		mat.particles_anim_v_frames = 1
		p.material = mat
		p.anim_offset_max = 1.0  # her parçacık rastgele bir kare seçer
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = life
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.gravity = Vector2(0, 1900)
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.scale_amount_min = smin
	p.scale_amount_max = smax
	p.color = color
	p.color_ramp = _fade
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


func _ring(pos: Vector2, color: Color, end_scale: float, time: float) -> void:
	var r := Sprite2D.new()
	r.texture = TEX_RING
	r.position = pos
	r.modulate = color
	r.scale = Vector2.ONE * 0.12
	add_child(r)
	var tw := r.create_tween().set_parallel()
	tw.tween_property(r, "scale", Vector2.ONE * end_scale, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "modulate:a", 0.0, time).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(r.queue_free)
