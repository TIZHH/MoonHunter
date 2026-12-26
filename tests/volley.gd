extends SceneTree

# 100 layouts, each replayed with all three weapon profiles. No auto-movement
# or entry skills. Sample one attack against high HP to avoid overkill bias.
func _initialize():
	call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var rng=RandomNumberGenerator.new()
	rng.seed=6217
	var report=[]
	for mask in 4:
		g.pair=[mask,(mask+1)%4]
		for pack in [false,true]:
			var totals=[0.0,0.0,0.0]
			var peaks=[0.0,0.0,0.0]
			var samples=13 if pack else 12
			for i in samples:
				var positions=[Vector2(rng.randf_range(60,140),0)]
				if pack:
					for j in 8: positions.append(Vector2.from_angle(rng.randf_range(-PI,PI))*rng.randf_range(70,260))
				for branch in 3:
					g.begin_hunt()
					g.enemies.clear()
					g.forms[mask]=branch
					for offset in positions:
						var e=g.spawn(3,g.hero+offset)
						e.hp=1000
						e.maxhp=1000
					var cd=g.attack(mask,g.hero,Vector2.RIGHT,0,1,-1,false,true)
					for frame in 40:
						if g.shots.is_empty(): break
						g.update_shots(1.0/60)
					var amount=g.dealt[mask]
					if not is_finite(amount) or amount<=0 or amount>400:
						printerr("FAIL invalid volley ",mask," ",branch," ",amount)
						quit(1)
						return
					totals[branch]+=amount/cd
					peaks[branch]=maxf(peaks[branch],amount)
			for j in 3: totals[j]=snappedf(totals[j]/samples,0.1)
			report.append({"mask":mask,"targets":9 if pack else 1,"damage_per_interval":totals,"max_volley":peaks})
	print(report)
	var file=FileAccess.open("res://.build/volley.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	quit()
