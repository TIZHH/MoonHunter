extends "res://scripts/view.gd"

# Combat runs entirely in this child. No profile, save path or RNG is inherited.
var drill=preload("res://scripts/boss_drill.gd").new()
var drill_ui=preload("res://scripts/drill_ui.gd").new()
var waiting=true
var finished=false
var lesson=0
var hard=false
var with_cards=false
var roster=[]
var opponent=false
var remainder=0.0
var menu_press=false

func _ready():
	prepare_view()
	var game=get_parent()
	configure(game)
	shake_on=game.shake_on
	subtle=game.subtle
	guide=false
	sound_hook=game.sound_hook
	reset_drill()

func configure(game):
	roster=Ledger.PAIRS[int(game.page/2)].duplicate()
	opponent=bool(game.page%2)

func prepare_battle():
	drill.setup(self,roster.duplicate(),opponent,lesson,with_cards,hard)

func reset_drill():
	waiting=true
	finished=false
	remainder=0.0
	buttons.clear()
	prepare_battle()
	# No roaming adds. Keep real projectiles, knots, cooldowns and hit detection.
	next_spawn=INF
	queue_redraw()

func record_run():
	pass

func on_bell_capture():
	drill.capture(self)

func leave():
	var game=get_parent()
	game.practice=null
	game.menu_press=false
	game.buttons.clear()
	game.queue_redraw()
	hide()
	set_process(false)
	queue_free()

func command(action):
	match action:
		"leave":
			leave()
			return
		"start":
			if finished: reset_drill()
			if not waiting: return
			waiting=false
			buttons.clear()
		"prev","next":
			if opponent: return
			lesson=posmod(lesson+(1 if action=="next" else -1),3)
			reset_drill()
		"hard":
			hard=not hard
			reset_drill()
		"cards":
			with_cards=not with_cards
			reset_drill()
		"reset": reset_drill()
	queue_redraw()

func handle(event):
	if event is InputEventMouseMotion:
		hover=event.position
		return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			menu_press=false
			if event.pressed:
				for b in buttons:
					if b[0].has_point(event.position):
						menu_press=true
						command(b[1])
						return
		elif event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and not waiting and not finished:
			cursor=event.position
			manual=not menu_press and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			request_card()
		return
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_ESCAPE,KEY_V: command("leave")
		KEY_ENTER,KEY_KP_ENTER: command("start")
		KEY_R: command("reset")
		KEY_LEFT: command("prev")
		KEY_RIGHT: command("next")
		KEY_F: command("hard")
		KEY_TAB: command("cards")
		KEY_Q:
			if waiting:
				roster.reverse()
				reset_drill()
			elif not finished: switch_mask()
		KEY_SPACE:
			if not waiting and not finished: do_dash()
		KEY_E:
			if not waiting and not finished:
				cursor=get_local_mouse_position()
				manual=not menu_press and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
				request_card()

func round_over():
	drill.observe(self)
	return mode=="end" or elapsed+0.00001>=drill.duration

func advance(dt):
	if waiting or finished: return
	step(dt)
	if round_over():
		finished=true
		buttons.clear()
		queued_card=false
		manual=false
		shaken=0.0

func _process(dt):
	if not get_window().has_focus(): return
	clock_time+=dt
	if not waiting and not finished:
		walking=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		cursor=get_local_mouse_position()
		manual=not menu_press and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if impact_time>0: impact_time-=dt
		else:
			remainder+=minf(dt,0.1)
			while remainder>=1.0/60 and not finished and impact_time<=0:
				remainder-=1.0/60
				advance(1.0/60)
	queue_redraw()

func _draw():
	buttons.clear()
	if not waiting and not finished: draw_fight()
	drill_ui.overlay(self)
