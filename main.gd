extends Node2D

# CRANKED SLOTS - Casino style cranked to 11!
# Theme: Everything exaggerated - too many symbols, too fast spins, too big wins, too much chaos.

const SYMBOLS = ["7", "BAR", "CHERRY", "DIAMOND", "BELL", "LEMON", "STAR", "WILD"]
const SYMBOL_COLORS = {
	"7": Color(1.0, 0.2, 0.2),
	"BAR": Color(0.9, 0.9, 0.2),
	"CHERRY": Color(1.0, 0.3, 0.4),
	"DIAMOND": Color(0.4, 0.8, 1.0),
	"BELL": Color(1.0, 0.8, 0.2),
	"LEMON": Color(1.0, 1.0, 0.3),
	"STAR": Color(1.0, 0.6, 1.0),
	"WILD": Color(0.2, 1.0, 0.6)
}

var credits: int = 1000
var bet: int = 10
var crank_level: float = 1.0
var spinning: bool = false
var reels: Array[Array] = []
var reel_nodes: Array[Node2D] = []
var win_amount: int = 0

var credits_label: Label
var crank_label: Label
var win_label: Label
var spin_button: Button
var overlay: ColorRect
var particles: GPUParticles2D

func _ready() -> void:
	var bg = ColorRect.new()
	bg.color = Color(0.05, 0.0, 0.15)
	bg.size = Vector2(1400, 900)
	bg.position = Vector2(-60, -90)
	add_child(bg)
	
	var title = Label.new()
	title.text = "CRANKED SLOTS"
	title.position = Vector2(480, 40)
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(1.0, 0.3, 0.6))
	add_child(title)
	
	for i in range(3):
		var reel = Node2D.new()
		reel.position = Vector2(300 + i * 220, 280)
		add_child(reel)
		reel_nodes.append(reel)
		reels.append([])
		_setup_reel(i)
	
	var canvas = CanvasLayer.new()
	add_child(canvas)
	
	credits_label = Label.new()
	credits_label.position = Vector2(80, 580)
	credits_label.add_theme_font_size_override("font_size", 40)
	credits_label.text = "CREDITS: 1000"
	canvas.add_child(credits_label)
	
	crank_label = Label.new()
	crank_label.position = Vector2(80, 640)
	crank_label.add_theme_font_size_override("font_size", 32)
	crank_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.2))
	crank_label.text = "CRANK: 1.0"
	canvas.add_child(crank_label)
	
	win_label = Label.new()
	win_label.position = Vector2(700, 580)
	win_label.add_theme_font_size_override("font_size", 48)
	win_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.4))
	win_label.text = ""
	canvas.add_child(win_label)
	
	spin_button = Button.new()
	spin_button.text = "SPIN (SPACE)"
	spin_button.position = Vector2(520, 620)
	spin_button.size = Vector2(240, 60)
	spin_button.pressed.connect(_on_spin)
	canvas.add_child(spin_button)
	
	overlay = ColorRect.new()
	overlay.color = Color(1, 0.5, 0, 0)
	overlay.size = Vector2(1280, 720)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(overlay)
	
	particles = GPUParticles2D.new()
	particles.position = Vector2(640, 360)
	particles.amount = 120
	particles.lifetime = 1.2
	particles.emitting = false
	particles.one_shot = true
	var mat = ParticleProcessMaterial.new()
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 180
	mat.initial_velocity_min = 100
	mat.initial_velocity_max = 400
	mat.scale_min = 0.5
	mat.scale_max = 2.0
	mat.color = Color(1.0, 0.8, 0.2)
	particles.process_material = mat
	add_child(particles)
	
	_update_ui()

func _setup_reel(index: int) -> void:
	var reel_node = reel_nodes[index]
	for j in range(5):
		var sym = Label.new()
		sym.add_theme_font_size_override("font_size", 48)
		sym.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sym.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sym.size = Vector2(160, 80)
		sym.position = Vector2(-80, -160 + j * 80)
		var symbol = SYMBOLS[randi() % SYMBOLS.size()]
		sym.text = symbol
		sym.add_theme_color_override("font_color", SYMBOL_COLORS[symbol])
		reel_node.add_child(sym)
		reels[index].append(sym)

func _on_spin() -> void:
	if spinning or credits < bet:
		return
	spinning = true
	credits -= bet
	win_amount = 0
	win_label.text = ""
	_update_ui()
	spin_button.disabled = true
	_do_spin()

func _do_spin() -> void:
	crank_level = min(crank_level + 0.25, 15.0)
	_update_ui()
	
	var flashes = int(12 + crank_level * 2)
	var delay = max(0.03, 0.12 - crank_level * 0.005)
	
	for i in range(flashes):
		await get_tree().create_timer(delay).timeout
		for reel_idx in range(3):
			_randomize_reel(reel_idx)
	
	_stop_reels()

func _randomize_reel(reel_idx: int) -> void:
	for sym_label in reels[reel_idx]:
		var symbol = SYMBOLS[randi() % SYMBOLS.size()]
		sym_label.text = symbol
		sym_label.add_theme_color_override("font_color", SYMBOL_COLORS[symbol])

func _stop_reels() -> void:
	var results = []
	for reel_idx in range(3):
		var final_symbol = SYMBOLS[randi() % SYMBOLS.size()]
		if crank_level > 8.0 and randf() < 0.15:
			final_symbol = "7"
		results.append(final_symbol)
		for sym_label in reels[reel_idx]:
			sym_label.text = final_symbol
			sym_label.add_theme_color_override("font_color", SYMBOL_COLORS[final_symbol])
	
	_check_win(results)
	spinning = false
	spin_button.disabled = false
	_update_ui()

func _check_win(results: Array) -> void:
	var win = 0
	var multiplier = 1.0 + (crank_level / 3.0)
	
	if results[0] == results[1] and results[1] == results[2]:
		match results[0]:
			"7":
				win = bet * 50
			"DIAMOND", "STAR":
				win = bet * 25
			"WILD":
				win = bet * 100
			"BAR":
				win = bet * 15
			_:
				win = bet * 8
		win = int(win * multiplier)
		_big_win(win)
	elif results[0] == results[1] or results[1] == results[2] or results[0] == results[2]:
		win = int(bet * 2 * multiplier)
		_small_win(win)
	
	if win > 0:
		credits += win
		win_amount = win
		win_label.text = "WIN: %d!" % win
		if win > bet * 10:
			crank_level = min(crank_level + 1.0, 15.0)
	
	_update_ui()

func _big_win(amount: int) -> void:
	particles.emitting = true
	particles.restart()
	var tween = create_tween()
	tween.tween_property(overlay, "color", Color(1.0, 0.8, 0.0, 0.5), 0.1)
	tween.tween_property(overlay, "color", Color(1.0, 0.8, 0.0, 0.0), 0.4)
	var cam = get_viewport().get_camera_2d()
	if cam:
		var shake_tween = create_tween()
		for i in range(8):
			shake_tween.tween_property(cam, "offset", Vector2(randf_range(-15, 15), randf_range(-15, 15)), 0.05)
		shake_tween.tween_property(cam, "offset", Vector2.ZERO, 0.1)

func _small_win(amount: int) -> void:
	overlay.color = Color(0.2, 1.0, 0.4, 0.3)
	await get_tree().create_timer(0.3).timeout
	overlay.color = Color(0, 0, 0, 0)

func _update_ui() -> void:
	credits_label.text = "CREDITS: %d" % credits
	crank_label.text = "CRANK: %.1f" % crank_level
	if credits < bet:
		spin_button.text = "OUT OF CREDITS"
		spin_button.disabled = true

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		if not spinning:
			_on_spin()
	if event is InputEventKey and event.pressed and event.keycode == KEY_R and credits < bet:
		credits = 1000
		crank_level = 1.0
		_update_ui()
		spin_button.disabled = false
		spin_button.text = "SPIN (SPACE)"
