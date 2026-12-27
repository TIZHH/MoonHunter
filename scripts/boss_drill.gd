extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/boss_drill.json"))
var duration:float=rules.duration
var title=""
var tip=""
var notice=""
var goal=0
var successes=0
var success_label=""
var notice_until=0.0
var judged_bell=0
var warned_knot=null

func setup(g,pair:Array,queen:bool,lesson:int,with_cards:bool,hard:bool):
	var index=3 if queen else clampi(lesson,0,2)
	var profile=rules.lessons[index]
	title=profile.title
	tip=profile.tip
	goal=int(profile.goal)
	success_label=profile.success
	successes=0
	judged_bell=0
	warned_knot=null
	notice=""
	notice_until=0.0
	g.pair=pair.duplicate()
	g.variant_index=0 if with_cards else g.Book.BARE
	g.trial_day=0
	g.hunt_seed=int(rules.seed)
	g.queen=queen
	g.bell_enabled=not queen
	g.cave_selected=false
	g.reed_selected=false
	g.star_selected=false
	g.wire_selected=false
	g.burrow_enabled=false
	g.coil_enabled=false
	g.road_flags=[1,g.Outpost.FLAG,2,0][index]
	# The normal reset prepares wave zero. Only play the entry cue for wave four.
	var sound=g.sound_hook
	g.sound_hook=Callable()
	g.begin_hunt(true)
	g.sound_hook=sound
	if with_cards:
		g.collection=[g.BAIT,g.WIND]
		g.deck=[0,1]
		g.other_deck=g.deck.duplicate()
	g.wave=4
	g.start_wave()
	var start=profile.hard_hero if hard and queen else profile.hero
	g.hero=Vector2(start[0],start[1])
	g.boss.p=Vector2(profile.boss[0],profile.boss[1])
	g.aim=g.hero.direction_to(g.boss.p)
	g.look=g.aim
	g.cursor=g.boss.p
	if hard:
		g.boss.hp=g.boss.maxhp*0.5
		g.boss_enraged=true
		g.boss.speed*=rules.enraged_speed
	if queen:
		g.loom.wait=rules.first_weave
		g.boss.cd=rules.first_volley
	else:
		# Real attack selection handles the lock, decoys and every later cycle.
		g.boss.pattern=2
		g.boss.cd=rules.first_bell

func _feedback(g,message):
	notice=message
	notice_until=g.elapsed+rules.feedback_seconds

func _reward(g,count):
	successes+=count
	_feedback(g,"%s · %d/%d"%[success_label,successes,goal])

# This hook also fires if the very first captured bolt kills the keeper,
# in which case no post survives for the end-of-step observer to inspect.
func capture(g):
	if g.bell_index<=judged_bell or g.bell_kind!=g.Outpost.FLAG: return
	judged_bell=g.bell_index
	_reward(g,1)

func observe(g):
	if g.elapsed>=notice_until: notice=""
	if g.queen:
		var active=g.loom.current()
		if g.loom.broken>successes:
			_reward(g,g.loom.broken-successes)
		elif warned_knot!=null and not is_same(active,warned_knot):
			_feedback(g,"收网前击破发光丝锚")
		warned_knot=active if not g.loom.line.is_empty() else null
		return
	if g.bell_index<=judged_bell: return
	if g.bell_kind==g.Outpost.FLAG:
		if g.bell_post.phase=="hostile":
			judged_bell=g.bell_index
			_feedback(g,"慢了一步 · 提前进入金圈")
		return
	var lanes=g.bell_lanes
	# The strike freezes these flags for the afterglow. Never infer a success
	# from unrelated weakness effects, HP changes or a dodge during the warning.
	if lanes.id==0 or lanes.warning: return
	judged_bell=g.bell_index
	if lanes.resonant and lanes.escaped:
		_reward(g,1)
	elif not lanes.resonant:
		_feedback(g,"钟响前先站进青色带")
	else:
		_feedback(g,"已对准 · 还要离开亮区")
