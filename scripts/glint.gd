extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/glint.json"))
var active=false
var ready=false
var forming=false
var owner=-1
var anchor=Vector2.ZERO
var anchored=false
var p=Vector2.ZERO
var target=Vector2.ZERO
var dir=Vector2.RIGHT
var duration:float=rules.duration
var delay=0.0
var left=0.0
var progress=0.0
var flash=0.0
var feedback=0.0
var hint=""
var hit=false
var heated=false
var uses=0

func begin(enabled:bool):
	active=enabled
	ready=false
	forming=false
	owner=-1
	anchor=Vector2.ZERO
	anchored=false
	p=Vector2.ZERO
	target=Vector2.ZERO
	dir=Vector2.RIGHT
	delay=0.0
	left=0.0
	progress=0.0
	flash=0.0
	feedback=0.0
	hint=""
	hit=false
	heated=false
	uses=0

func _place(g):
	owner=g.pair[1-g.hand]
	anchor=g.hero
	anchored=false
	# A following shade may move its sprite, but the cast's original
	# anchor stays fixed. Only the newest living shade pins the reflection.
	for i in range(g.zones.size()-1,-1,-1):
		var z=g.zones[i]
		if z.k=="shade" and z.t>0:
			anchor=z.get("anchor",z.get("p",g.hero))
			anchored=true
			break
	var axis=g.reed.a.direction_to(g.reed.b)
	var foot=g.reed.a+axis*axis.dot(anchor-g.reed.a)
	p=g.bound(foot*2.0-anchor)

func _prompt(g):
	if forming:
		hint="后备面具正在显影"
	elif anchored:
		hint="留身定镜 · 普攻命中触发"+g.MASKS[owner]+"夹击"
	else:
		hint=g.MASKS[owner]+"镜影 · 普攻命中触发夹击"

func arm(g):
	if not active: return
	# A return refreshes a single opportunity. No delayed attacks are queued.
	left=duration
	delay=rules.delay
	forming=delay>0
	ready=not forming
	progress=0.0
	flash=0.0
	feedback=0.0
	hit=false
	heated=false
	_place(g)
	_prompt(g)
	target=g.hero
	dir=p.direction_to(target)
	g.fx("ring",p,g.HUES[owner],rules.delay,32)

func tick(g,dt):
	if not active: return
	if flash>0:
		flash=maxf(0.0,flash-dt)
	if feedback>0:
		feedback=maxf(0.0,feedback-dt)
		if feedback<=0: hint=""
	if left<=0: return
	left=maxf(0.0,left-dt)
	progress=1.0-left/duration
	if left<=0.000001:
		left=0.0
		delay=0.0
		progress=1.0
		forming=false
		ready=false
		hint=""
		return
	var prior=owner
	var fixed=anchored
	_place(g)
	if forming:
		delay=maxf(0.0,delay-dt)
		if delay<=0.000001:
			delay=0.0
			forming=false
			ready=true
			g.fx("ring",p,g.MINT,0.19,26)
			_prompt(g)
			return
	if prior!=owner or fixed!=anchored: _prompt(g)

func contact(g,mask,e,origin) -> bool:
	# Combat also checks the projectile's hand revision. This second test
	# covers immediate blade and staff hits and a swap before the next tick.
	if not active or not ready or e==null or mask!=g.current(): return false
	var victim=e if e.hp>0 else g.nearest(e.p,rules.retarget_range)
	# Never send a null priority into the fox's automatic bullet search.
	# If the last mob died, keep the remaining window for a new contact.
	if victim==null: return false
	_place(g)
	ready=false
	left=0.0
	progress=1.0
	flash=rules.flash
	uses+=1
	hit=true
	target=victim.p
	dir=p.direction_to(target)
	if dir==Vector2.ZERO and origin is Vector2: dir=origin.direction_to(target)
	if dir==Vector2.ZERO: dir=Vector2.RIGHT
	var crossing=g.fire_crossing(p,target)
	heated=crossing!=null
	if heated:
		# Ignite before the shot so the stag can carry fire on its bounces.
		# Wolf's own blast already ignites and controls its elemental reaction.
		if owner!=g.WOLF: g.ignite(victim,0,owner,false)
		g.fx("ring",crossing,g.FLAME,0.21,22)
		g.fx("ember",crossing,g.FLAME,0.19,0,target)
	feedback=rules.feedback
	hint=g.MASKS[owner]+"镜影 · "+g.post_shot.rules[owner].name+(" · 穿火点燃" if heated else "")
	# Consume before dispatch. The four existing mask bolts deal indirect
	# damage and cannot trigger this contact, another cast, or a bond strike.
	g.post_shot.fire(g,p,owner,victim)
	return true
