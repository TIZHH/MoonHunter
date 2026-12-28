extends "res://tests/hook_reversal.gd"

var t

# Move only the rope clock for exact sweeps, without moving the bystanders.
func drag(delta,dt):
	g.hero=g.bound(g.hero+delta)
	g.elapsed+=dt
	t.tick(g,dt)

func cut():
	check(f.cut(g,f.p,f.p,0,g.current(),"冲刺"),"armed knot starts a tow")

func steering():
	var hook=setup(g.CROW)
	g.hero=Vector2(640,175)
	hook.p=g.hero+Vector2(320,-60)
	hook.dir=hook.p.direction_to(g.hero)
	g.foes._warn(g,hook,g.foes.rules.hook,g.hero,false)
	g.elapsed=3.0
	g.stage.tick(g,DT)
	var knot=f.p
	attack_at(knot)
	for i in 40:
		g.update_shots(DT)
		if not f.valid(): break
	reversed_hook(hook,knot,g.CROW)
	check(t.active and t.valid_target(hook) and t.origin==knot and t.partner==g.FOX,"real arrow starts a rope with the other mask")
	check(g.stage.warning and t.goal!=null and g.stage._inside(g,t.goal),"suggested pull lands inside announced lane")
	frames(2)
	check(t.p==knot and hook.p==knot,"stationary hunter does not auto-drag")
	key(KEY_Q)
	frames(5,Vector2.LEFT)
	check(g.current()==g.FOX and t.partner==g.FOX and t.p.x<knot.x and t.p.y==knot.y,"lateral drag keeps the original partner")
	frames(4,Vector2.DOWN)
	check(t.p.y>knot.y and not t.latched,"rope follows the hunter toward the water")
	frames(21,Vector2.DOWN)
	var locked=t.p
	check(t.latched and g.stage._inside(g,locked) and hook.ice<=0,"enters the warning without premature frost")
	frames(7,Vector2.UP)
	frames(6,Vector2.RIGHT)
	check(t.p.y==locked.y and t.p.x>locked.x and hook.p==t.p and t.origin==knot,"latched rope only moves along the lane")
	check(not t.steer(g,Vector2.UP*180),"skills cannot unseat the knot")

func sweep():
	var hook=setup(g.STAG)
	var first=g.spawn(0,hook.p.lerp(f.p,0.5))
	var already_iced=g.spawn(0,hook.p.lerp(f.p,0.7))
	var old_pos=already_iced.p
	g.chill(already_iced,3)
	cut()
	check(already_iced.p==old_pos and not t.contains(already_iced),"first pull leaves frozen bystanders alone")
	check(t.targets.size()==2 and t.valid_target(first) and f.pulled==1,"initial bystander uses one slot")
	var middle=t.p.lerp(g.hero,0.5)
	var special=g.spawn(0,middle)
	special.standard=true
	var frozen=g.spawn(0,middle)
	g.chill(frozen,3)
	var second=g.spawn(0,middle)
	drag(Vector2.ZERO,DT)
	check(t.caught==0 and not t.valid_target(second),"stationary rope ignores overlapping targets")
	second.p+=Vector2.DOWN*31
	drag(Vector2.DOWN*48,0.25)
	check(t.valid_target(second) and not t.valid_target(special) and not t.valid_target(frozen),"rope interior catches only available ordinary mobs")
	check(t.targets.size()==3 and t.caught==1 and f.pulled==2 and second.get("towed_until",0)==hook.towed_until,"initial and swept bodies share two slots and a deadline")
	var spare=g.spawn(0,t.p)
	g.damage(second,999,false,g.STAG)
	g.damage(hook,999,false,g.STAG)
	var old=first.p
	drag(Vector2.RIGHT*20,0.08)
	check(t.active and first.p.x>old.x and not t.valid_target(spare) and t.caught==1,"dead members never free slots while survivors keep moving")
	g.damage(first,999,false,g.STAG)
	drag(Vector2.ZERO,DT)
	check(not t.active and t.targets.is_empty(),"empty spent rope releases all references")

func empty_rope():
	var hook=setup(g.WOLF)
	cut()
	check(t.goal==null and t.partner==g.STAG,"no lane before the warning")
	g.damage(hook,999,false,g.WOLF)
	drag(Vector2.ZERO,DT)
	check(t.active and not t.valid_target(hook),"killing the hook does not forfeit unused slots")
	# Test the outside of the moving knot, away from the hunter end.
	var edge=g.spawn(0,t.p+Vector2(45,0))
	edge.p.y-=t.rules.width+edge.r
	var outer=g.spawn(0,edge.p+Vector2.UP)
	var other=g.spawn(0,t.p+Vector2.RIGHT*75)
	drag(Vector2.RIGHT*100,0.3)
	check(not t.valid_target(outer) and t.valid_target(edge) and t.valid_target(other) and t.caught==2,"swept rim is inclusive and two empty slots can fill together")
	drag(Vector2.LEFT*100,0.3)
	check(t.caught==2 and f.pulled==2 and t.targets.size()==3,"retracing the sweep cannot double-count")
	g.elapsed=hook.towed_until
	t.tick(g,DT)
	check(not t.active and t.left==0 and not t.valid_target(other),"exact bind deadline releases the rope")

func edges_and_reset():
	var hook=setup(g.FOX)
	for ratio in [0.3,0.6]: g.spawn(0,hook.p.lerp(f.p,ratio))
	cut()
	var before=t.p
	drag(Vector2.RIGHT*100,DT)
	check(is_equal_approx(before.distance_to(t.p),t.rules.speed*DT),"sudden movement is speed-limited")
	for corner in [g.FIELD.end,g.FIELD.position]:
		check(t.steer(g,corner-t.p) and t.p.is_equal_approx(corner),"knot can reach corner")
		check(t.targets.size()==3 and t.targets.all(func(e):return g.bound(e.p)==e.p),"all members remain in arena")
		check(t.targets.size()==3 and t.targets[1].p!=t.targets[2].p,"wall folds the outer slot inward")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not t.active and not t.latched and t.partner==-1 and t.targets.is_empty() and t.goal==null,"next act starts clean")
	hook=setup(g.CROW)
	var home=g.hero
	frames(ceili(hook.windup/DT)+1)
	check(not t.active and t.targets.is_empty() and g.hp==7 and g.hero.distance_to(hook.launch)<home.distance_to(hook.launch),"ordinary hook still pulls and hurts")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.reversal
	t=g.tow
	steering()
	sweep()
	empty_rope()
	edges_and_reset()
	print("tide tow failures: ",errors)
	quit(1 if errors else 0)
