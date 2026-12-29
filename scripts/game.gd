extends "res://scripts/view.gd"

var sounds={}
var channels=[]
var channel=0
var config=ConfigFile.new()
var accumulator=0.0
const RunSave=preload("res://scripts/hunt_save.gd")
const TrialRoom=preload("res://scripts/growth_trial.gd")
const BOOK_CHALLENGES={
	"spider":{"lesson":TrialRoom.Lesson.WEB,"title":"引蛛反猎"},
	"lantern":{"lesson":TrialRoom.Lesson.ARROW,"title":"引箭连战"},
	"reaver":{"lesson":TrialRoom.Lesson.REAVER,"title":"回刃对练"},
	"mantis":{"lesson":TrialRoom.Lesson.DUET,"title":"镰铃连战"},
	"oracle":{"lesson":TrialRoom.Lesson.DUET,"title":"镰铃连战"}
}
var save_path=""
var menu_press=false
var trial_room=null
var _range_cache=null

func _try_growth(index):
	if mode!="growth" or index<0 or index>=free_build.offers.size(): return
	free_build.focus=index
	_open_range(free_build.offers[index])

func _open_range(choice,lesson=TrialRoom.Lesson.NONE):
	if _range_cache==null:
		_range_cache=TrialRoom.new()
		add_child(_range_cache)
	trial_room=_range_cache
	trial_room.ui_pressed=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	trial_room.open(self,choice,lesson==TrialRoom.Lesson.NONE,lesson)

func _leave_trial():
	if trial_room==null: return
	trial_room.hide()
	trial_room.sound_hook=Callable()
	trial_room=null
	hover=Vector2(-1,-1)
	queue_redraw()

func _ready():
	prepare_view()
	if get_tree().current_scene==self:
		save_path="user://firefly-night.dat"
		checkpoint=RunSave.read(self,save_path)
	config.load("user://hunter-v2.cfg")
	sound_on=config.get_value("options","sound",true)==true
	shake_on=config.get_value("options","shake",true)==true
	subtle=config.get_value("options","subtle",false)==true
	guide=config.get_value("options","guide",true)==true
	best=config.get_value("records","best",0)
	best_win=config.get_value("records","win",false)==true
	if DisplayServer.get_name()!="headless":
		make_audio()
		sound_hook=emit_sound

func save_config():
	if save_path!="user://firefly-night.dat": return
	config.set_value("options","sound",sound_on)
	config.set_value("options","shake",shake_on)
	config.set_value("options","subtle",subtle)
	config.set_value("options","guide",guide)
	config.set_value("records","best",best)
	config.set_value("records","win",best_win)
	if config.save("user://hunter-v2.cfg")!=OK: save_failed=true

func save_boundary():
	if save_path.is_empty(): return
	var data={} if mode=="free_result" else RunSave.snapshot(self)
	save_failed=not RunSave.write(self,save_path,data)
	if not save_failed: checkpoint=data

func title_actions():
	return ([] if checkpoint.is_empty() else ["restore"])+["free_open","help","settings"]

func make_audio():
	for i in 12:
		var player=AudioStreamPlayer.new()
		add_child(player)
		channels.append(player)
	var specs={"critical":[2100,145,0.14,0.23],"arrow":[880,260,0.09,0.45],"slash":[380,65,0.14,0.64],"zap":[940,110,0.11,0.35],
		"ember":[1160,96,0.16,0.54],"split":[480,1570,0.12,0.24],
		"frost":[1860,320,0.23,0.32],"shatter":[1930,118,0.21,0.52],
		"weave":[410,1010,0.32,0.08],"pluck":[1540,198,0.21,0.16],
		"pursuit":[330,1130,0.19,0.14],"silk":[1250,175,0.22,0.18],
		"raise":[210,548,0.32,0.10],"thud":[155,37,0.28,0.29],"lantern":[600,1420,0.44,0.01],
		"gun":[123,31,0.18,0.61],"ready":[420,1200,0.23,0.02],"swap":[188,950,0.20,0.19],
		"crack":[1600,430,0.105,0.47],"dash":[240,100,0.18,0.78],"hurt":[230,38,0.22,0.32],
		"bell":[191,188,0.72,0.0],"warning":[332,115,0.44,0.08],"parry":[1720,625,0.21,0.16],"boom":[120,22,0.32,0.38],"click":[750,452,0.066,0.05]}
	for id in specs:
		var s=specs[id]
		var wav=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=22050
		var frames=int(s[2]*wav.mix_rate)
		var raw=PackedByteArray()
		raw.resize(frames*2)
		var phase=0.0
		for j in frames:
			var t=float(j)/frames
			phase+=lerpf(s[0],s[1],t)*TAU/wav.mix_rate
			var vol=pow(1-t,2)*minf(t*55,1)
			var sample_value=lerpf(sin(phase),visual_rng.randf_range(-1,1),s[3])
			if id=="critical":
				sample_value=sample_value*0.56+sin(phase*0.18)*0.74+sin(phase*1.65)*0.22
			if id=="shatter":
				# A short brittle attack followed by the low impact of the shot.
				sample_value=sample_value*exp(-4*t)+0.66*sin(phase*0.078)*minf(1,t*18)
			if id=="bell":
				var overtones=sin(phase*2.72)*0.52+sin(phase*4.13)*0.39+sin(phase*6.8)*0.19
				sample_value=sin(phase)*0.93+overtones*exp(-3*t)
			raw.encode_s16(j*2,int(8400*vol*sample_value))
		wav.data=raw
		sounds[id]=wav

func emit_sound(id,rng=null):
	if not sound_on: return
	var ch=channels[channel]
	ch.stream=sounds[id]
	ch.volume_db=-7 if id in ["arrow","gun","zap","slash","crack","split","shatter"] else -3
	ch.pitch_scale=(visual_rng if rng==null else rng).randf_range(0.96,1.04)
	ch.play()
	channel=(channel+1)%channels.size()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="fight":
		queued_card=false
		mode="pause"
		buttons.clear()
		manual=false
		queue_redraw()

func manual_input():
	return not menu_press and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

func _process(dt):
	if trial_room!=null:
		trial_room.advance(dt)
		return
	if mode not in ["pause","end"]: clock_time+=dt
	if mode=="fight":
		walking=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		cursor=get_local_mouse_position()
		manual=manual_input()
		if impact_time>0:
			impact_time-=dt
		else: accumulator+=minf(dt,0.1)
		while accumulator>=1.0/60 and mode=="fight" and impact_time<=0:
			step(1.0/60)
			accumulator-=1.0/60
		# Checkpoints describe spent levels and stars. Let queued picks settle first.
		if mode=="fight" and night.active and elapsed>=night.next_save and night.gold==0 and night.pending==0:
			save_boundary()
			night.next_save+=night.rules.interval
		if mode!="fight":
			buttons.clear()
			if mode=="free_menu": update_roads()
			if mode in ["free_menu","free_result"]: save_boundary()
			if mode=="free_result":
				best=maxi(best,kills)
				best_win=best_win or win
				save_config()
	queue_redraw()

func new_hunt(continuous=false):
	_leave_trial()
	pair=(night.PAIRS[0] if continuous else Ledger.PAIRS[0]).duplicate()
	variant_index=Book.BARE
	trial_day=0
	free_build.begin(self)
	begin_hunt(false,false,true)
	night.prepare(self,continuous)
	update_roads()
	mode="free_menu"
	accumulator=0.0

func update_roads():
	var f=free_build
	var selected_roads=[]
	for i in f.roads.size():
		selected_roads.append(f.rules.roads[i][f.roads[i]])
	glade_selected=selected_roads[0]=="glade"
	mill_selected=selected_roads[0]=="mill"
	bamboo_selected=selected_roads[0]=="bamboo"
	drum_selected=selected_roads[0]=="drum"
	mist_selected=selected_roads[0]=="mist"
	resin_selected=selected_roads[0]=="resin"
	tomb_selected=selected_roads[0]=="tomb"
	eclipse_selected=selected_roads[0]=="eclipse"
	plumes_selected=selected_roads[0]=="plumes"
	ferry_enabled=selected_roads[0]=="ferry"
	reed_selected=selected_roads[1]=="reed"
	cave_selected=selected_roads[1]=="cave"
	sail_selected=selected_roads[1]=="sail"
	twin_selected=selected_roads[1]=="twin"
	honey_selected=selected_roads[1]=="honey"
	shoal_selected=selected_roads[1]=="shoal"
	river_selected=selected_roads[1]=="river"
	gale_selected=selected_roads[1]=="gale"
	marsh_selected=selected_roads[1]=="marsh"
	silent_selected=selected_roads[1]=="silent"
	market_selected=selected_roads[1]=="market"
	puppet_selected=selected_roads[1]=="plain"
	star_selected=selected_roads[2]=="star"
	lance_selected=selected_roads[2]=="lance"
	cart_selected=selected_roads[2]=="cart"
	imprint_selected=selected_roads[2]=="imprint"
	roller_selected=selected_roads[2]=="roller"
	alley_selected=selected_roads[2]=="alley"
	powder_selected=selected_roads[2]=="powder"
	pendulum_selected=selected_roads[3]=="pendulum"
	guard_selected=selected_roads[3]=="guard"
	lake_selected=selected_roads[3]=="lake"
	well_selected=selected_roads[3]=="well"
	maw_selected=selected_roads[3]=="maw"
	dock_selected=selected_roads[3]=="dock"
	saw_selected=selected_roads[3]=="saw"
	span_selected=selected_roads[3]=="span"
	quarry_selected=selected_roads[3]=="quarry"
	wire_selected=selected_roads[3]=="wire"
	queen=selected_roads[4]=="queen"
	road_flags=1 if selected_roads[1]=="bridge" else 0
	if selected_roads[2]=="outpost": road_flags|=Outpost.FLAG
	if selected_roads[3]=="forge": road_flags|=2
	hunt.route=0
	if wave==2 and selected_roads[2] in ["priest","trapper"]:
		hunt.route=1 if selected_roads[2]=="priest" else 2

func free_road_name():
	return wave_name()

func launch_wave():
	update_roads()
	free_build.apply(self)
	starting_pair=pair.duplicate()
	if night.active and free_build.edit==1: starting_pair.reverse()
	accumulator=0.0
	start_wave()
	if free_build.edit==1: exchange_decks()
	save_boundary()

func _replay_night(immediate):
	if mode!="free_result" or not night.active: return
	# Preserve the menu's pair order (used by Tab), not the last active hand.
	var partners=pair.duplicate()
	var lead=pair.find(starting_pair[0])
	new_hunt(true)
	pair=partners
	free_build.edit=lead
	hover=Vector2(-1,-1)
	if immediate: launch_wave()

func camp_action(action,v):
	if night.active and action not in ["free_start","free_pair","free_edit"]: return
	var f=free_build
	match action:
		"free_pair":
			if f.cycle==0 and f.round_index()==0:
				var pairs=night.PAIRS if night.active else Ledger.PAIRS
				pair=pairs[(pairs.find(pair)+1)%pairs.size()].duplicate()
		"free_edit": f.edit=v
		"free_road":
			f.roads[wave]=posmod(f.roads[wave]+v,f.rules.roads[wave].size())
			update_roads()
		"free_blade":
			if f.tier()>=3 and f.mains[f.edit]==THROW:
				f.returns[f.edit]=not f.returns[f.edit]
		"free_wind":
			if f.tier()>=3 and f.mains[f.edit]==WIND:
				f.wind[f.edit]=posmod(f.wind[f.edit]+v,3)
		"free_refund": f.refund()
		"free_bulk":
			var i=absi(v)-1
			if i>=0 and i<f.stats.size(): f.adjust(i,f.remaining() if v>0 else -f.stats[i])
		"free_stat": f.adjust(absi(v)-1,signi(v))
		"free_main","free_link":
			var link=action=="free_link"
			var options=f.rules.links if link else f.rules.mains
			var id=f.links[f.edit] if link else f.mains[f.edit]
			f.select(f.edit,link,options[posmod(options.find(id)+v,options.size())])
		"free_start":
			launch_wave()
			return
	if f.cycle>0 or f.round_index()>0: save_boundary()

func activate(action,v=0,_right=false):
	if action=="free_leave": action="title"
	var challenge=null
	if action=="creature_duet":
		if mode!="creatures" or not night.active or trial_room!=null: return
		challenge=BOOK_CHALLENGES.get(night.creatures.rows[creature_index].id)
		if challenge==null: return
	play_fx("click")
	buttons.clear()
	match action:
		"quit": get_tree().quit()
		"title":
			if imprint.echo or bell_kind in [WELL,ROLLER,RIVER,ALLEY,GALE,DOCK,TOMB,SAW,POWDER] or bell_river.notice_left>0 or bell_roller.notice_left>0 or bell_roller.broken: reset_bells()
			elif wave==4: clear_saw_echo()
			if plumes.active:
				plumes.begin(false)
				pluck.clear()
			if eclipse.active:
				eclipse.begin(false)
				eclipse_reply.clear()
			if tomb.active:
				tomb.begin(false)
				soul.clear()
			if resin.active:
				resin.begin(false)
				sap.clear()
			if mist.active:
				mist.begin(false)
				bloom.clear()
			if alley.active:
				alley.begin(false)
				rubble.clear()
			if roller.active:
				roller.begin(false)
				bank.clear()
			if rope_span.active:
				rope_span.begin(false)
				rigging.clear()
			if saw.active:
				saw.begin(false)
				saw_counter.clear()
			if powder.active:
				powder.begin(false)
				kegs.clear()
			if market.active:
				market.begin(false)
				lamplight.clear()
			if silent.active:
				silent.begin(false)
				howl.clear()
			if marsh.active:
				marsh.begin(false)
				marsh_surge.clear()
			if gale.active:
				gale.begin(false)
				drift.clear()
			if river.active:
				river.begin(false)
				lantern.clear()
			if shoal.active:
				shoal.begin(false)
				ripple.clear()
			if dock.active:
				dock.begin(false)
				chimes.clear()
			if maw.active:
				maw.begin(false)
				feast.clear()
			if well.active:
				sling.clear()
				well.begin(false)
			if reversal.active:
				tow.clear()
				tow_assist.clear()
				reversal.begin(false)
			blade.reset()
			wind_evo.reset()
			night.active=false
			free_build.reset()
			partner_attack.reset()
			growth.reset()
			mode="title"
			title_index=0
		"restore":
			if mode=="title" and not checkpoint.is_empty():
				var data=checkpoint.duplicate(true)
				if not RunSave.valid(self,data): return
				if data.has("night_version"):
					new_hunt(true)
					night.restore(self,data)
					return
				new_hunt()
				RunSave.restore(self,data)
				update_roads()
				if data.mode=="fight": launch_wave()
		"free_open":
			if mode not in ["title","help"]: return
			if not checkpoint.is_empty(): mode="replace"
			else: new_hunt(true)
		"replace":
			if mode=="replace": new_hunt(true)
		"free_continue":
			if night.active or mode!="free_result" or not win: return
			free_build.continue_run()
			wave=free_build.stage
			hp=8
			win=false
			mode="free_menu"
			update_roads()
			save_boundary()
		"free_retry":
			if mode=="free_result" and not night.active: new_hunt()
		"night_retry","night_repick":
			_replay_night(action=="night_retry")
		"help","settings": mode=action
		"pause":
			if mode=="fight":
				queued_card=false
				mode="pause"
		"resume":
			if mode=="pause": mode="fight"
		"creatures":
			if mode=="free_menu" and night.active: mode="creatures"
		"creature_pick":
			if mode=="creatures": creature_index=posmod(v,night.creatures.rows.size())
		"creature_duet":
			_open_range([pair[free_build.edit],-1],challenge.lesson)
		"creature_back":
			if mode=="creatures": mode="free_menu"
		"night_drill":
			if night.active and mode=="free_menu":
				_open_range([pair[free_build.edit],-1],TrialRoom.Lesson.SWAP)
		"night_king":
			if night.active and mode=="free_menu":
				_open_range([pair[free_build.edit],-1],TrialRoom.Lesson.KING)
		"night_practice":
			if night.active and mode=="free_menu":
				_open_range([pair[free_build.edit],growth.SHAPES[0]])
		"night_stat": night.take_stat(self,v)
		"night_skill": night.take_skill(self,v)
		"night_e":
			if mode=="growth" and night.active: night.open_skill(self)
		"night_back":
			if mode=="night_skill" and not free_build.offers.is_empty(): mode="growth"
		"night_edit":
			if mode=="night_skill" and free_build.ranks[1-night.editing]<4:
				night.editing=1-night.editing
				night.focus=0
		"growth_trade":
			if night.active or mode!="growth" or free_build.offers.is_empty(): return
			free_build.traded+=1
			free_build.offers.clear()
			fx("note",hero,GOLD,1.0,0,Vector2.ZERO,0,0,"下波 +%d 点"%free_build.rules.trade_points)
			mode="fight"
			accumulator=0.0
			play_fx("ready")
		"growth_take":
			if mode!="growth" or v<0 or v>=free_build.offers.size(): return
			var item=free_build.offers[v]
			if growth.take(item[0],item[1]):
				free_build.offers.clear()
				if night.active:
					night.gold-=1
					night.done(self,MASKS[item[0]]+" · "+growth.card(item[0],item[1]).name)
					return
				fx("note",hero,HUES[item[0]],1.0,0,Vector2.ZERO,0,0,MASKS[item[0]]+" · "+growth.card(item[0],item[1]).name)
				mode="fight"
				accumulator=0.0
				play_fx("split")
		"sound","subtle","shake","guide":
			match action:
				"sound": sound_on=not sound_on
				"subtle": subtle=not subtle
				"shake": shake_on=not shake_on
				"guide": guide=not guide
			save_config()
		"fullscreen":
			var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		_:
			if mode=="free_menu": camp_action(action,v)
	queue_redraw()

func _input(event):
	if trial_room!=null:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F11,KEY_M]:
			activate("fullscreen" if event.keycode==KEY_F11 else "sound")
			return
		if trial_room.handle(event): _leave_trial()
		return
	# A press that starts on a menu must not aim the first shot at the button.
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		menu_press=event.pressed and mode!="fight"
	if event is InputEventMouseMotion:
		hover=event.position
		if mode=="growth":
			for b in buttons:
				if b[0].has_point(hover) and b[1]=="growth_take": free_build.focus=b[2]
		if mode in ["night_stat","night_skill"]:
			for b in buttons:
				if b[1]==mode and b[0].has_point(hover): night.focus=b[2]
		if mode=="title":
			var actions=title_actions()
			for b in buttons:
				if b[0].has_point(hover) and b[1] in actions: title_index=actions.find(b[1])
	if event is InputEventMouseButton and event.pressed:
		var right=event.button_index==MOUSE_BUTTON_RIGHT
		if not right and event.button_index!=MOUSE_BUTTON_LEFT: return
		if mode=="free_menu" and right:
			for b in buttons:
				if b[1]=="free_stat" and b[0].has_point(event.position):
					activate("free_bulk",b[2])
					break
			return
		if mode=="growth" and right:
			for b in buttons:
				if b[1]=="growth_take" and b[0].has_point(event.position):
					_try_growth(b[2])
					break
			return
		if mode=="fight" and right:
			cursor=event.position
			manual=manual_input()
			request_card()
			return
		for b in buttons:
			if b[0].has_point(event.position) and not right:
				activate(b[1],b[2],right)
				return
	if not event is InputEventKey or not event.pressed or event.echo: return
	var k=event.keycode
	if k==KEY_KP_ENTER: k=KEY_ENTER
	if k>=KEY_KP_0 and k<=KEY_KP_9: k=KEY_0+(k-KEY_KP_0)
	if k==KEY_F11:
		activate("fullscreen")
		return
	if k==KEY_M:
		activate("sound")
		return
	if mode in ["night_stat","night_skill"]:
		var count=night.stat_offers.size() if mode=="night_stat" else night.choices(self).size()
		if k in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:
			night.focus=posmod(night.focus+(-1 if k in [KEY_LEFT,KEY_UP] else 1),count)
			hover=Vector2(-1,-1)
		elif k>=KEY_1 and k<KEY_1+count: activate(mode,k-KEY_1)
		elif k==KEY_ENTER: activate(mode,night.focus)
		elif k==KEY_Q: activate("night_edit")
		elif k in [KEY_ESCAPE,KEY_R]: activate("night_back")
		return
	if mode=="growth":
		var f=free_build
		if k in [KEY_LEFT,KEY_RIGHT]:
			f.focus=posmod(f.focus+(1 if k==KEY_RIGHT else -1),f.offers.size())
			hover=Vector2(-1,-1)
		if k in [KEY_UP,KEY_DOWN]:
			if night.active: f.focus=posmod(f.focus+(1 if k==KEY_DOWN else -1),f.offers.size())
			else: f.focus_other_mask()
			hover=Vector2(-1,-1)
		if k==KEY_V: _try_growth(f.focus)
		if k==KEY_R: activate("night_e" if night.active else "growth_trade")
		if k>=KEY_1 and k<KEY_1+f.offers.size(): activate("growth_take",k-KEY_1)
		if k==KEY_ENTER: activate("growth_take",f.focus)
		return
	if mode=="creatures":
		if k in [KEY_LEFT,KEY_RIGHT]: activate("creature_pick",creature_index+(-1 if k==KEY_LEFT else 1))
		if k==KEY_ENTER: activate("creature_duet")
		if k in [KEY_ESCAPE,KEY_B]: activate("creature_back")
		return
	if mode=="free_menu":
		if k==KEY_B: activate("creatures")
		if k==KEY_V and night.active: activate("night_practice")
		if k==KEY_T and night.active: activate("night_king")
		if k>=KEY_1 and k<=KEY_4: activate("free_stat",(k-KEY_1+1)*(-1 if event.shift_pressed else 1))
		if k in [KEY_A,KEY_D]: activate("free_main",-1 if k==KEY_A else 1)
		if k in [KEY_W,KEY_S]: activate("free_link",-1 if k==KEY_W else 1)
		if k==KEY_R: activate("night_drill" if night.active else "free_refund")
		if k==KEY_TAB: activate("free_pair")
		if k==KEY_G: activate("free_road",-1 if event.shift_pressed else 1)
		if k==KEY_Q: activate("free_edit",1-free_build.edit)
		if k==KEY_F:
			var f=free_build
			activate("free_blade" if f.mains[f.edit]==THROW else "free_wind",-1 if event.shift_pressed else 1)
		if k==KEY_ENTER: activate("free_start")
		if k==KEY_ESCAPE: activate("title")
		return
	match mode:
		"free_result":
			if night.active:
				if k==KEY_R: activate("night_retry")
				if k==KEY_TAB: activate("night_repick")
			elif k==KEY_ENTER and win: activate("free_continue")
			elif k==KEY_R: activate("free_retry")
			if k in [KEY_ESCAPE,KEY_T]: activate("title")
		"title":
			var actions=title_actions()
			if k in [KEY_UP,KEY_DOWN]: title_index=posmod(title_index+(1 if k==KEY_DOWN else -1),actions.size())
			if k==KEY_ENTER: activate(actions[title_index])
			if k==KEY_P: activate("free_open")
		"replace":
			if k==KEY_Y: activate("replace")
			if k in [KEY_N,KEY_ESCAPE]: activate("title")
		"help":
			if k==KEY_ENTER: activate("free_open")
			if k==KEY_ESCAPE: activate("title")
		"settings":
			if k>=KEY_1 and k<=KEY_5: activate(["sound","shake","fullscreen","subtle","guide"][k-KEY_1])
			if k in [KEY_ENTER,KEY_ESCAPE]: activate("title")
		"pause":
			if k in [KEY_ENTER,KEY_ESCAPE]: activate("resume")
			if k==KEY_T: activate("title")
		"fight":
			if k==KEY_ESCAPE: activate("pause")
			if k==KEY_SPACE: do_dash()
			if k==KEY_Q: switch_mask()
			if k==KEY_E:
				cursor=get_local_mouse_position()
				manual=manual_input()
				request_card()
