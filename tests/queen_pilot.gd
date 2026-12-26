extends SceneTree
var g
func _initialize():
	call_deferred("run")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	var errors=0
	for dodge in [false,true]:
		var hits={}
		var total=0
		var broken=0
		g.sound_hook=func(id):
			if id=="hurt": hits[g.last_hit]=hits.get(g.last_hit,0)+1
		for a in 4:
			for b in range(a+1,4):
				var outcomes=[]
				var victories=0
				for variant in 3:
					seed(71+variant)
					g.pair=[a,b]
					g.variant_index=variant
					g.begin_hunt()
					g.queen=true
					g.wave=4
					g.power=2.65
					g.awake=0
					g.start_wave()
					for f in 60*110:
						if g.mode=="end": break
						var dest=g.CENTER+Vector2(331,165)*Vector2.from_angle(f/60.0*0.88)
						if dodge and g.loom.left>0.22 and g.loom.danger(g,dest) and g.hero.distance_to(g.boss.p)>140:
							var k=g.loom.current()
							var gap=g.loom.line[1].lerp(g.loom.line[2],0.5)
							dest=k.p if g.hero.distance_to(k.p)<135 else gap
						g.walking=g.hero.direction_to(dest)
						if g.swap_cd<=0 and g.elapsed>0.9: g.switch_mask()
						if g.dash_cd<=0 and ((dodge and not g.loom.line.is_empty() and g.loom.left<0.2 and g.loom.danger(g,g.hero+g.walking*39)) or g.hero.distance_to(g.boss.p)<68): g.do_dash()
						g.step(1.0/60)
					if g.mode!="end": errors+=1
					victories+=int(g.win)
					total+=int(g.win)
					broken+=g.loom.broken
					outcomes.append([int(g.survived),g.hp,g.loom.broken])
				print(g.pair," wins=",victories," seconds,hp,broken ",outcomes)
		print("dodge=",dodge," wins ",total,"/18 anchors ",broken," damage ",hits)
	quit(1 if errors else 0)
