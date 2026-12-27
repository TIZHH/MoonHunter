extends SceneTree

# Run only with APPDATA redirected beneath the project's .build directory.
func _initialize():
	call_deferred("run")

func run():
	var target=ProjectSettings.globalize_path("res://.build/trial-save-test/").replace("\\","/")
	if not OS.get_user_data_dir().replace("\\","/").begins_with(target):
		printerr("Use the dedicated .build/trial-save-test APPDATA path")
		quit(1)
		return
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var g=current_scene
	g.set_process(false)
	g.best=4
	g.best_win=false
	g.daily_best={}
	g.last_result={}
	g.save_config()
	g.activate("daily")
	var day=g.pending_day
	g.activate("trial_pick")
	g.activate("go")
	if g.mode=="replace": g.activate("replace")
	g.elapsed=3.1
	g.hero=g.trial.sites[0]
	g.cast_card()
	g.impact_time=0
	g.elapsed=29.99
	g._process(0.02)
	var offered=g.choices.duplicate()
	reload_current_scene()
	await scene_changed
	g=current_scene
	g.set_process(false)
	g.activate("restore")
	var ok=g.mode=="reward" and g.trial_day==day and g.lit==1 and g.choices==offered
	g.activate("skip")
	g.activate("continue")
	g.hp=0
	g.kills=111
	g._process(0.02)
	reload_current_scene()
	await scene_changed
	g=current_scene
	g.set_process(false)
	ok=ok and g.checkpoint.is_empty() and g.best==4 and not g.best_win
	ok=ok and g.last_result==g.daily_best and g.daily_best.get("day")==day and g.daily_best.get("lit")==1 and g.last_result.get("kills")==111
	print("trial saved, resumed, finished and reloaded: ",ok)
	g.ledger=g.Ledger.new()
	g.subtle=true
	g.guide=false
	g.trained=false
	g.activate("pick")
	g.activate("variant")
	g.activate("go")
	g.queen=true
	g.wave=4
	g.awake=1
	g.start_wave()
	g.damage(g.boss,99999)
	g._process(0.02)
	var code=g.Ledger.encode(g.last_result)
	reload_current_scene()
	await scene_changed
	g=current_scene
	g.set_process(false)
	ok=ok and g.ledger.records.has(1) and g.ledger.duo==[1] and g.Ledger.encode(g.ledger.records[1])==code and code!=""
	print("ledger and share code reloaded: ",ok)
	ok=ok and g.subtle and not g.guide and not g.trained
	print("feedback settings reloaded: ",ok)
	quit(0 if ok else 1)
