extends "res://scripts/boss_practice.gd"

# Use the isolated practice input loop and the real fourth-act battle.
# Only the selected wire and its original guard run in this encounter.
var span=preload("res://scripts/span_drill.gd").new()
var span_ui=preload("res://scripts/span_ui.gd").new()
var won=false
var times={}
var best_time=0.0
var new_best=false

func loadout_key():
	return Vector3i(roster[0],int(with_cards),int(hard))

func prepare_battle():
	won=false
	new_best=false
	best_time=times.get(loadout_key(),0.0)
	span.setup(self,roster,with_cards,hard)
	look=Vector2(1,-1).normalized()
	wire.start_single(self,coil.rules.index)
	span.observe(self)

func direct_wave(dt):
	wire.tick_single(self,dt)
	var fired=coil.shots_fired
	coil.tick(self,dt)
	# Keep a reference before any fire wall can intercept on the spawn frame.
	if coil.shots_fired>fired: span.shot=shots.back()

func round_over():
	span.observe(self)
	won=hp>0 and span.remaining()==0
	if won:
		new_best=best_time==0 or elapsed<best_time
		if new_best:
			best_time=elapsed
			times[loadout_key()]=best_time
		play_fx("ready")
		return true
	return hp<=0 or elapsed+0.00001>=span.duration

func command(action):
	match action:
		"prev","next": return
		"lead":
			roster.reverse()
			reset_drill()
		_: super.command(action)

func handle(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_T:
				command("leave")
				return
			KEY_Q:
				if waiting or finished:
					command("lead")
					return
	super.handle(event)

func draw_monster(e):
	super.draw_monster(e)
	if not e.get("span_target",false): return
	var p=Vector2(roundf(e.p.x),maxf(69,roundf(e.p.y)-e.r-29))
	for row in 4:
		var half=8-row*2
		draw_rect(Rect2(p.x-half-2,p.y+row*2-2,half*2+4,6),INK)
	for row in 4:
		var half=8-row*2
		draw_rect(Rect2(p.x-half,p.y+row*2,half*2,2),WHITE if row==0 else GOLD)

func draw_wire_hint():
	if wire.phase=="warning" and with_cards and card_cd<=0 and next_card()==SILK and hero.is_equal_approx(CENTER):
		draw_encounter_label("按 E 定下丝线 · 趁金线还亮着向右上走",GOLD,true)
	else:
		super.draw_wire_hint()

func draw_wave_progress():
	var left=maxf(0,span.duration-elapsed)
	var hue=RED if left<4 else GOLD
	mid("清掉金标小怪",524,41,21,WHITE,true)
	mid("%d / %d"%[span.total-span.remaining(),span.total],651,41,23,MINT,true)
	mid("%04.1f 秒"%(ceilf(left*10)/10),770,41,21,hue,true)
	draw_rect(Rect2(0,62,1280*left/span.duration,3),hue)

func draw_score():
	button(Rect2(962,11,139,43),"备战  R","reset")
	button(Rect2(1110,11,147,43),"退出  Esc","leave")

func _draw():
	buttons.clear()
	draw_fight()
	span_ui.overlay(self)
