extends "res://tests/ferry_play.gd"

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	f=g.glade
	key(KEY_ENTER)
	key(KEY_TAB)
	key(KEY_ENTER)
	check(g.pair==[g.CROW,g.WOLF] and g.deck.is_empty() and f.active,"first new pair")
	g.manual=true
	g.cursor=f.patches[0]
	frames(24)
	check(g.grass.frost[0]>0 and g.grass.can_prime(g,0),"arrows and reticle")
	await snap("grass_ice")
	key(KEY_Q)
	frames(19)
	await snap("grass_paired")
	frames(15)
	check(g.grass.left[0]>0 and g.grass.frost[0]>0,"shotgun adds fire")
	g.invul=30
	g.attack_cd=99
	g.manual=false
	frames(244)
	check(f.phase=="track" and f.fire_target==0,"natural pursuit")
	await snap("grass_track")
	frames(50)
	check(f.phase=="lock" and f.frozen_trip,"locked ice")
	await snap("grass_lock")
	g.subtle=true
	await snap("grass_low")
	frames(45)
	check(f.traps==1 and g.grass.blooms==1 and g.grass.blasts==1,"double reaction")
	await snap("grass_trip")
	g.subtle=false
	g.new_hunt()
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=8.0
	g.hero=f.patches[1]
	key(KEY_E)
	g.attack_cd=INF
	frames(21)
	check(g.wisp.patch_index==1 and g.grass.frost[1]>0,"wisp seeks frost on left")
	await snap("grass_wisp")
	g.damage(g.wisp.foe,999.0,false,g.FOX)
	check(g.wisp.captured and g.grass.blooms==1 and g.grass.frost[1]==0,"wisp discharges ice once")
	frames(44)
	check(g.mode=="growth","normal draft remains")
	key(KEY_1)
	check(g.mode=="fight" and g.growth.owned[0]==[0],"fight resumes")
	print("grass play failures: ",errors)
	quit(int(errors>0))
