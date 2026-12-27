extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/mask_pass.json"))
var source=-1
var left=0
var armed=false
var visited=[]
var notice_at=0.0

func enhanced(id,cards,bare=false):
	return bare or id>=2 or cards.count(cards[id])>=2

func count_for(game,id):
	return int(rules.enhanced if enhanced(id,game.collection,game.bare_start()) else rules.standard)

func begin(game,old,id):
	source=old
	left=count_for(game,id)
	armed=false
	notice_at=0.0

# Only a real weapon attack arms this. A miss keeps the charge. Disarm before
# resolving the hit so a ricochet, a field or a shatter cannot spend it twice.
func take(game,target):
	armed=false
	if left<=0: return false
	left-=1
	var rule=rules.effects[source]
	if source==game.CROW:
		for e in game.enemies:
			if e.hp>0 and target.p.distance_to(e.p)<=rule.radius: game.chill(e,3,source)
	return true

func resolve(game,target):
	var rule=rules.effects[source]
	var point=target.p
	var color=game.HUES[source]
	match source:
		game.CROW:
			game.fx("frost_ring",point,color,0.3,rule.radius)
			for e in game.enemies:
				if e.hp>0 and point.distance_to(e.p)<=rule.radius:
					game.damage(e,rule.damage*game.power,false,source)
		game.FOX:
			game.deflect(point,1.0,rule)
			game.slash(point,Vector2.RIGHT,rule.radius,TAU,rule.damage,-1,false)
		game.WOLF:
			game.fx("ring",point,color,0.27,rule.radius)
			game.burst(point,game.FLAME,12)
			for e in game.enemies:
				if e.hp>0 and point.distance_to(e.p)<=rule.radius:
					game.ignite(e,0,source)
					game.damage(e,rule.damage*game.power,false,source)
		game.STAG:
			var burning=target.burn>0
			var cold=target.frost>0 or target.ice>0
			var pos=point
			game.fx("bolt",point+Vector2.UP*88,color,0.2,1,point)
			game.damage(target,rule.damage*game.power,false,source)
			visited.append(target)
			for i in int(rule.jumps):
				var e=game.nearest(pos,rule.radius,visited)
				if e==null: break
				visited.append(e)
				game.fx("bolt",pos,color,0.24,1,e.p)
				if burning: game.ignite(e,0,source)
				elif cold: game.chill(e,1,source)
				game.damage(e,rule.damage*game.power,false,source)
				pos=e.p
			visited.clear()
	game.impact_time=maxf(game.impact_time,0.025)
	game.play_fx(rule.cue)
	if game.elapsed>=notice_at:
		notice_at=game.elapsed+0.65
		game.fx("reaction",point,color,0.65,0,Vector2.ZERO,0,0,game.MASKS[game.current()]+"借"+game.MASKS[source]+"·"+rule.name)
