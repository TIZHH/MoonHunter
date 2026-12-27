extends RefCounted

var rules=preload("res://scripts/bell_gale.gd").rules
var hits=0
var broken=false
var shattered=false
var notice=""
var notice_left=0.0

func clear():
	hits=0
	broken=false
	shattered=false
	notice=""
	notice_left=0.0

func fade(dt):
	notice_left=maxf(0,notice_left-dt)

# Only a feather from the current volley that physically strikes
# the keeper counts. Each threshold pays once, independent of Q.
func contact(g,owner,power):
	var e=g.boss
	hits+=1
	if hits==rules.threshold:
		broken=true
		e.weak=maxf(e.weak,rules.weak)
		notice="逆风破防 · 守钟者易伤"
		if g.gale.shots>=2: notice+=" · 累计 %d 发碎钟"%rules.late_threshold
	elif hits==rules.late_threshold and g.gale.shots>=2:
		shattered=true
		e.weak=maxf(e.weak,rules.long_weak)
		notice="双阵碎钟 · 追加重击并延长易伤"
		g.damage(e,rules.damage*power,false,owner)
	else: return
	notice_left=rules.notice
	g.fx("ring",e.p,g.GOLD,0.36,106 if shattered else 72)
	g.burst(e.p,g.GOLD,16 if shattered else 9)
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.075 if shattered else 0.045)
	g.shaken=maxf(g.shaken,0.12 if shattered else 0.07)
