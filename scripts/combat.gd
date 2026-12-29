extends Node2D

const FIELD = Rect2(54, 87, 1172, 528)
const CENTER = Vector2(640, 354)
const MASKS = ["霜鸦", "赤狐", "烬狼", "鸣鹿"]
const Book=preload("res://scripts/card_book.gd")
const Armory=preload("res://scripts/armory.gd")
const Ember=preload("res://scripts/night_ember.gd")
const WallContact=preload("res://scripts/night_wall_contact.gd")
const MaskPass=preload("res://scripts/mask_pass.gd")
const MaskTraits=preload("res://scripts/mask_traits.gd")
const MaskBond=preload("res://scripts/mask_bond.gd")
var traits=MaskTraits.new()
var bond=MaskBond.new()
var weapon_contact=null
var blade_tip=null
var hand_revision=0
var resonant_start=null
var resonance_uses=0
const ElementTools=preload("res://scripts/element_tools.gd")
var elements_tool=ElementTools.new()
# Armed only during the weapon’s own sword or staff attack, never its borrowed follow-up.
var weapon_swing=false
var fox_links=preload("res://scripts/fox_links.gd").new()
var crow_links=preload("res://scripts/crow_links.gd").new()
var crow_notice_at=0.0
var wolf_links=preload("res://scripts/wolf_links.gd").new()
var wolf_notice_at=0.0
var stag_links=preload("res://scripts/stag_links.gd").new()
var stag_notice_at=0.0
var partner_attack=preload("res://scripts/partner_attack.gd").new()
var growth=preload("res://scripts/mask_growth.gd").new()
var other_card_cd=0.0
var blade=preload("res://scripts/return_blade.gd").new()
var wind_evo=preload("res://scripts/wind_evolution.gd").new()
var wind_counter=preload("res://scripts/wind_counter.gd").new()
var borrowed=MaskPass.new()
var other_borrowed=MaskPass.new()
var other_deck=[1,0]
var other_slot=0
var other_power=1.0
var mask_cd=0.0
var masteries=[0,0,0,0]
var strikes=[0,0,0,0]
var opener_pending=[false,false,false,false]
var other_combo=0
var forms=[0,0,0,0]
var hunter=Book.balance.hunter
const CARDS=Book.NAMES
var pool_size=CARDS.size()
var weighted_draft=true
const HUES = [Color("80deff"),Color("ff6984"),Color("ffb451"),Color("bda0ff")]
const INK = Color("090e20")
const WHITE = Color("fff6de")
const RED = Color("ff4662")
const GOLD = Color("ffd485")
const FLAME = Color("ff8041")
const MINT = Color("6df6d0")
const WAVE_NAMES = ["林间初猎", "暗影突袭", "荆棘围城", "长夜将尽", "守钟者"]
const CROW = 0
const FOX = 1
const WOLF = 2
const STAG = 3
const WIND = 0
const THROW = 1
const ECHO = 2
const SHADE = 3
const FIRE = 4
const ICE = 5
const BAIT = 6
const FUSE = 7
const PURSUIT = 8
const SILK = 9
var silk=Book.links.net
var dash_primed=false
var dash_plus=false
var dash_cast={}
var thread_anchor=null
var thread_corner=null
var thread_owner=-1
var thread_plus=false
var pursuit_casts=0
var thread_hits=0
var ember_bursts=0
const BOSS = 4
const Hunt=preload("res://scripts/elite_hunt.gd")
const MoonHare=preload("res://scripts/moon_hare.gd")
var hare=MoonHare.new()
var ferry=preload("res://scripts/ferry.gd").new()
var ferry_enabled=false
var glade_selected=false
var spiders=preload("res://scripts/loom_spiders.gd").new()
var mill=preload("res://scripts/windmill.gd").new()
var mill_selected=false
var bamboo=preload("res://scripts/bamboo.gd").new()
const BambooStrike=preload("res://scripts/bamboo_strike.gd")
var bamboo_selected=false
var drum_selected=false
var plumes_selected=false
var plumes=preload("res://scripts/feather_hill.gd").new()
var pluck=preload("res://scripts/feather_reply.gd").new()
var eclipse_selected=false
var eclipse=preload("res://scripts/eclipse_court.gd").new()
var eclipse_reply=preload("res://scripts/eclipse_reply.gd").new()
var tomb_selected=false
var tomb=preload("res://scripts/twin_tomb.gd").new()
var soul=preload("res://scripts/tomb_sweep.gd").new()
var resin_selected=false
var resin=preload("res://scripts/resin_slope.gd").new()
var sap=preload("res://scripts/resin_path.gd").new()
var mist_selected=false
var mist=preload("res://scripts/mist_grove.gd").new()
var bloom=preload("res://scripts/spore_bloom.gd").new()
var drum=preload("res://scripts/drum.gd").new()
var drum_beat=preload("res://scripts/drum_beat.gd").new()
var glade=preload("res://scripts/glade.gd").new()
var grass=preload("res://scripts/grass_fire.gd").new()
var grass_wire=preload("res://scripts/grass_wire.gd").new()
var grass_fire=grass.left
var wisp_enabled=false
var wisp=preload("res://scripts/wisp.gd").new()
var lamp_enabled=false
var lamp=preload("res://scripts/lamp_moth.gd").new()
var shell_enabled=false
const WIRE=32
var coil_enabled=false
var coil=preload("res://scripts/coil_guard.gd").new()
var coil_round=preload("res://scripts/coil_round.gd").new()
var wire_selected=false
var wire=preload("res://scripts/live_wire.gd").new()
var thread_conducted=false
var dash_owner=-1
const STAR=16
var pendulum=preload("res://scripts/pendulum.gd").new()
var pendulum_selected=false
var guard=preload("res://scripts/mirror_guard.gd").new()
var guard_selected=false
var lake=preload("res://scripts/thin_ice.gd").new()
var lake_selected=false
var well_selected=false
var span_selected=false
var rope_span=preload("res://scripts/rope_bridge.gd").new()
var rigging=preload("res://scripts/bridge_rigging.gd").new()
var saw_selected=false
var saw=preload("res://scripts/saw_hall.gd").new()
var saw_counter=preload("res://scripts/saw_counter.gd").new()
var dock_selected=false
var dock=preload("res://scripts/sunken_dock.gd").new()
var chimes=preload("res://scripts/dock_chimes.gd").new()
var maw_selected=false
var maw=preload("res://scripts/moon_maw.gd").new()
var feast=preload("res://scripts/feast.gd").new()
var well=preload("res://scripts/gravity_well.gd").new()
var sling=preload("res://scripts/star_sling.gd").new()
var aimed_swing=false
var quarry=preload("res://scripts/quarry.gd").new()
var quarry_selected=false
const LANCE=64
const SAIL=128
const QUARRY=256
const IMPRINT=512
const WELL=1024
const ROLLER=2048
const RIVER=4096
const ALLEY=8192
const GALE=16384
const POWDER=262144
var bell_powder=preload("res://scripts/bell_powder.gd").new()
var kick=preload("res://scripts/keg_kick.gd").new()
const SAW=131072
var bell_saw=preload("res://scripts/bell_saw.gd").new()
const TOMB=65536
var bell_tomb=preload("res://scripts/bell_tomb.gd").new()
const DOCK=32768
var bell_dock=preload("res://scripts/bell_dock.gd").new()
var bell_gale=preload("res://scripts/bell_gale.gd").new()
var gale_echo=preload("res://scripts/gale_echo.gd").new()
var bell_alley=preload("res://scripts/bell_alley.gd").new()
var wall_echo=preload("res://scripts/wall_echo.gd").new()
var bell_river=preload("res://scripts/bell_river.gd").new()
var river_echo=preload("res://scripts/river_echo.gd").new()
var bell_roller=preload("res://scripts/bell_roller.gd").new()
var bell_well=preload("res://scripts/bell_well.gd").new()
var return_stars=preload("res://scripts/return_stars.gd").new()
var lance=preload("res://scripts/lance.gd").new()
var lance_selected=false
var cart=preload("res://scripts/fire_cart.gd").new()
var imprint_selected=false
var powder_selected=false
var powder=preload("res://scripts/powder_store.gd").new()
var kegs=preload("res://scripts/keg_blast.gd").new()
var alley_selected=false
var alley=preload("res://scripts/breach_alley.gd").new()
var rubble=preload("res://scripts/rubble.gd").new()
var roller_selected=false
var roller=preload("res://scripts/roller.gd").new()
var bank=preload("res://scripts/rock_bank.gd").new()
var imprint=preload("res://scripts/imprint.gd").new()
var cart_selected=false
var star_selected=false
var burrow_enabled=false
var burrow=preload("res://scripts/burrow.gd").new()
var star=preload("res://scripts/starfall.gd").new()
var relic=preload("res://scripts/star_relic.gd").new()
var bell_star=preload("res://scripts/bell_star.gd").new()
const REED=64
var night=preload("res://scripts/night.gd").new()
var waves=preload("res://scripts/hunt_waves.gd").new()
var free_build=preload("res://scripts/free_build.gd").new()
var glint_enabled=false
var glint=preload("res://scripts/glint.gd").new()
var reed_selected=false
var reed=preload("res://scripts/reed.gd").new()
const CAVE=8
var brute_enabled=false
var brute=preload("res://scripts/crystal_brute.gd").new()
var cave_selected=false
var puppet_selected=false
var puppet=preload("res://scripts/puppeteer.gd").new()
var honey_selected=false
var market_selected=false
var market=preload("res://scripts/wind_market.gd").new()
var lamplight=preload("res://scripts/lamp_rescue.gd").new()
var silent_selected=false
var silent=preload("res://scripts/silent_hall.gd").new()
var howl=preload("res://scripts/hound_rush.gd").new()
var marsh_selected=false
var marsh=preload("res://scripts/storm_marsh.gd").new()
var marsh_surge=preload("res://scripts/marsh_surge.gd").new()
var gale_selected=false
var gale=preload("res://scripts/gale_pass.gd").new()
var drift=preload("res://scripts/gale_drift.gd").new()
var river_selected=false
var river=preload("res://scripts/lantern_river.gd").new()
var lantern=preload("res://scripts/lantern_return.gd").new()
var shoal_selected=false
var shoal=preload("res://scripts/moon_shoal.gd").new()
var ripple=preload("res://scripts/ripple.gd").new()
var honey=preload("res://scripts/honey.gd").new()
var honey_sting=preload("res://scripts/honey_sting.gd").new()
var twin_selected=false
var twin=preload("res://scripts/twin_scythe.gd").new()
var sail_selected=false
var sail=preload("res://scripts/tide_sail.gd").new()
var bell_sail=preload("res://scripts/bell_sail.gd").new()
var bell_quarry=preload("res://scripts/bell_quarry.gd").new()
var cave=preload("res://scripts/echo_cave.gd").new()
var bell_echo=preload("res://scripts/bell_echo.gd").new()
var valve_enabled=false
var valve=preload("res://scripts/forge_valve.gd").new()
var kiln=preload("res://scripts/forge_shift.gd").new()
var thief_enabled=false
var thief=preload("res://scripts/bolt_thief.gd").new()
var crab=preload("res://scripts/ice_crab.gd").new()
var reversal=preload("res://scripts/hook_reversal.gd").new()
var tow=preload("res://scripts/tide_tow.gd").new()
var tow_assist=preload("res://scripts/tow_assist.gd").new()
var hunt=Hunt.new()
const PLAYER_RADIUS = 12.0
const SHOT_RADIUS = 7.0
const CHARGE_DISTANCE = 307.0
const CHARGE_SPEED = 590.0
const SHOT_HIT_RADIUS = 21.0
const ARC_REACH = 448.0
var relay=Book.balance.relay
var relay_notice_at=0.0
# Preview and combat each sample synchronously. Never attach this temporary data to a zone.
var relay_sample={"element":-1,"source":null,"point":Vector2.ZERO,"left":0}
var fuse=Book.balance.fuse
var crossing=Book.balance.fire_crossing
var elements=Book.balance.elements
var element_notice_at=0.0
var decoy=Book.balance.decoy
var reserve_bait=null
var return_targets=[]
var shade_rules=Book.balance.shade
var surge=Book.balance.post_dash
const SURGE_NAMES=["霜线冻结","雷刃弹反","雷火点燃","雷束跳电"]
var crossing_notice_at=0.0
const WIND_REACH = 225.0
const SLAM_RADIUS = 106.0
const SLAM_WINDUP = 0.92
const SLAM_REACH = 158.0
const SWING_TIME = 0.16
const BLADE_EDGE = 0.62
const TELEGRAPH = 1.65
const RAID_TIMES = [[10.0,21.0],[8.0,19.0],[7.0,18.0],[5.0,13.0,21.0]]
const RAID_LABELS = ["兽群奔袭","两翼夹击","重甲推进","暗影合围","纵向夹击","铁壁分进","金旗齐射"]
const BANNER=6
var banner=Book.balance.banner
var banner_won=false
var free_card=false
var banner_notice=""
var banner_until=0.0
const MOB_LIMIT = 72
var visual_rng=RandomNumberGenerator.new()
var encounter_rng=RandomNumberGenerator.new()
var hunt_seed=0
const Trial=preload("res://scripts/trial.gd")
var trial=Trial.new()
var trial_day=0
const Outpost=preload("res://scripts/outpost.gd")
const ALL_ROADS=1|2|Outpost.FLAG
var outpost=Outpost.new()
var post_shot=preload("res://scripts/post_shot.gd").new()
var road_flags=0
var stage=preload("res://scripts/route_stages.gd").new()
var foes=preload("res://scripts/route_foes.gd").new()
var lit=0
var last_result={}
const Ledger=preload("res://scripts/ledger.gd")
var ledger=Ledger.new()
var medals=""
var prior_result={}
var prior_best=false
var daily_best={}
var new_record=false
var starting_pair=[]
var starting_variant=0
var raid={}
var raid_index=0

var mode = "title"
var pair = [0,1]
var variant_index = 0
const BUILDS = {
	1: [["贴身碎冰",WIND,SHADE],["隔空斩首",THROW,FUSE],["踏雪双斩",PURSUIT,SILK]],
	2: [["贴脸狙击",SHADE,FUSE],["守火墙",WIND,BAIT],["冰火双墙",PURSUIT,ICE]],
	3: [["守双塔",ECHO,BAIT],["移动长廊",THROW,FIRE],["牵雷穿林",SILK,WIND]],
	12: [["引信爆破",FUSE,SHADE],["冰弹飞刀",ICE,THROW],["火线收刀",SILK,PURSUIT]],
	13: [["雷影斩",ECHO,BAIT],["绕柱割草",BAIT,WIND],["跃雷阵",PURSUIT,THROW]],
	23: [["雷火阵地",ECHO,BAIT],["移动炮组",SHADE,FUSE],["引雷入火",BAIT,SILK]]
}
# Each physical card has a unique index in the collection, including duplicates.
var collection = []
var deck = []
var awake = -1
var hand = 0
var slot = 0
var choices = []
var wave = 0
var elapsed = 0.0
var survived = 0.0
var kills = 0
var gems = 0
var power = 1.0
var hp = 8
var hero = CENTER
var aim = Vector2.RIGHT
var look = Vector2.RIGHT
var moving = false
var manual = false
var cursor = CENTER
var walking = Vector2.ZERO
var invul = 0.0
var card_cd = 0.0
const BUFFER=0.20
var queued_card=false
var hit_dir=Vector2.ZERO
var hit_left=0.0
var subtle=false
var dash_cd = 0.0
var dash = 0.0
var dash_dir = Vector2.RIGHT
var attack_fired=false
var attack_cd = 0.0
var combo = 0
var buff = -1
var buff_end = 0.0
var buff_plus = false
var shaken = 0.0
var flash = 0.0
var next_spawn = 0.0
var enemies = []
var shots = []
var zones = []
var effects = []
var free_effects=[]
const MAX_FREE_EFFECTS=384
var delayed = []
var drops = []
var boss = null
var mirror=null
var bell_enabled=false
var bell_roads=[]
var bell_index=0
var bell_kind=0
var bell_windup=0.0
var bell_lanes=preload("res://scripts/bell_lanes.gd").new()
var bell_forge=bell_lanes.forge
var bell_post=preload("res://scripts/bell_post.gd").new()
const Loom=preload("res://scripts/loom.gd")
var loom=Loom.new()
var queen=false
var win = false
var swaps = 0 # Skill casts. Keep the original field name for v1 saves.
var parries = 0
var dealt = [0.0,0.0,0.0,0.0]
var final_hits = [0,0,0,0]
var combo_hits = [0,0,0,0]
var boss_enraged = false
var stage_notice = 0.0
var healed = 0
var last_card = ""
var previous_card=-1
var previous_site=Vector2.ZERO
var throw_site=Vector2.ZERO
var link_notice=""
var fresh_link=-1
var shown_link=-1
# Per starting turn, including the opposite masks on a three-card loop.
enum { UNPLAYED, ATTEMPTED, LANDED }
var link_results=PackedByteArray([0,0,0,0,0,0,0,0])
var previous_turn=-1
var bonus_turn=-1
var net_turn=-1
var reviewed_wave=false
var impact_time = 0.0
var attacking = 0.0
var swing_dir=Vector2.RIGHT
var stride_distance=0.0
var last_hit = ""
var announcement = 0.0
var sound_hook: Callable

func play_fx(id):
	if sound_hook.is_valid():
		sound_hook.call(id)

func current():
	return pair[hand]

func bare_start():
	return starting_variant==Book.BARE

func next_card():
	return -1 if deck.is_empty() else collection[deck[slot]]

func starter():
	if variant_index==Book.BARE: return ["无牌开局"]
	var build=BUILDS[pair.min()*10+pair.max()][variant_index].duplicate()
	if pair[0]>pair[1]:
		var first=build[1]
		build[1]=build[2]
		build[2]=first
	return build

func begin_hunt(repeat_seed=false,first_ferry=true,first_glade=false):
	masteries=[0,0,0,0]
	hand=0
	forms=[0,0,0,0]
	hunt=Hunt.new()
	if trial_day: road_flags=0
	elif not repeat_seed: road_flags=ALL_ROADS
	if not repeat_seed: queen=false
	if trial_day or not repeat_seed:
		bell_enabled=not trial_day
		shell_enabled=not trial_day
		thief_enabled=not trial_day
		valve_enabled=not trial_day
		brute_enabled=not trial_day
		burrow_enabled=not trial_day
		coil_enabled=not trial_day
		lamp_enabled=not trial_day
		wisp_enabled=not trial_day
		glint_enabled=not trial_day
		cave_selected=false
		sail_selected=false
		twin_selected=false
		honey_selected=false
		shoal_selected=false
		market_selected=false
		silent_selected=false
		marsh_selected=false
		gale_selected=false
		river_selected=false
		puppet_selected=false
		reed_selected=false
		pendulum_selected=false
		guard_selected=false
		lake_selected=false
		well_selected=false
		saw_selected=false
		span_selected=false
		dock_selected=false
		maw_selected=false
		quarry_selected=false
		lance_selected=false
		cart_selected=false
		imprint_selected=false
		roller_selected=false
		powder_selected=false
		alley_selected=false
		star_selected=false
		wire_selected=false
		ferry_enabled=not trial_day and first_ferry
		mill_selected=false
		bamboo_selected=false
		drum_selected=false
		eclipse_selected=false
		plumes_selected=false
		tomb_selected=false
		resin_selected=false
		mist_selected=false
		glade_selected=not trial_day and not first_ferry and first_glade
	starting_pair=pair.duplicate()
	starting_variant=variant_index
	if not repeat_seed:
		pool_size=CARDS.size()
		weighted_draft=true
		hunt_seed=Trial.seed_for(trial_day) if trial_day else randi()
	lit=0
	collection = starter().slice(1)
	choices = []
	healed = 0
	deck = range(collection.size())
	other_deck=deck.duplicate()
	other_deck.reverse()
	awake = -1
	wave = 0
	hp = 8
	survived = 0.0
	kills = 0
	swaps = 0
	parries = 0
	pursuit_casts=0
	thread_hits=0
	ember_bursts=0
	dealt.fill(0.0)
	final_hits.fill(0)
	combo_hits.fill(0)
	last_hit = ""
	gems = 0
	power = 1.0
	win = false
	if not free_build.active: start_wave()

# Both masks draw from the same collection, but keep their own order and cursor.
func exchange_decks():
	if free_build.active:
		var remaining=card_cd
		card_cd=other_card_cd
		other_card_cd=remaining
	hand_revision+=1
	hand=1-hand
	var saved=deck
	deck=other_deck
	other_deck=saved
	var pos=slot
	slot=other_slot
	other_slot=pos
	var strength=power
	power=other_power
	other_power=strength
	var count=combo
	combo=other_combo
	other_combo=count
	var gift=borrowed
	borrowed=other_borrowed
	other_borrowed=gift

func switch_mask():
	if mask_cd>0: return
	exchange_decks()
	if not free_build.ranks.is_empty(): night.reactions.switched(self)
	if glint.active: glint.tick(self,0.0)
	mask_cd=MaskPass.rules.switch_seconds
	queued_card=false
	attacking=0
	announcement=0
	fx("ring",hero,HUES[current()],0.22,48)
	play_fx("swap")

# Each fork keeps its own choice for a retry. Trial routes always use the original map.
func road_option():
	if trial_day: return 0
	match wave:
		1: return 1
		2: return Outpost.FLAG
		3: return 2
	return 0

func road_id():
	if wave==1 and reed_selected and not trial_day: return REED
	if wave==1 and cave_selected and not trial_day: return CAVE
	if wave==2 and star_selected and not trial_day: return STAR
	if wave==3 and wire_selected and not trial_day: return WIRE
	return road_flags & road_option()

# Route order follows the map, not the numeric order of the save bits.
func bell_itinerary():
	var result=[]
	if bell_enabled and not trial_day and not queen:
		if free_build.active and tomb_selected: result.append(TOMB)
		if free_build.active and gale_selected: result.append(GALE)
		elif free_build.active and river_selected: result.append(RIVER)
		elif free_build.active and sail_selected: result.append(SAIL)
		elif cave_selected: result.append(CAVE)
		for flag in [1,Outpost.FLAG,2]:
			if flag==Outpost.FLAG and free_build.active and powder_selected: result.append(POWDER)
			elif flag==Outpost.FLAG and free_build.active and alley_selected: result.append(ALLEY)
			elif flag==Outpost.FLAG and free_build.active and roller_selected: result.append(ROLLER)
			elif flag==Outpost.FLAG and free_build.active and imprint_selected: result.append(IMPRINT)
			elif flag==Outpost.FLAG and lance_selected: result.append(LANCE)
			elif flag==Outpost.FLAG and star_selected: result.append(STAR)
			elif flag==2 and free_build.active and saw_selected: result.append(SAW)
			elif flag==2 and free_build.active and dock_selected: result.append(DOCK)
			elif flag==2 and free_build.active and well_selected: result.append(WELL)
			elif flag==2 and free_build.active and quarry_selected: result.append(QUARRY)
			elif flag==2 and wire_selected: result.append(WIRE)
			elif road_flags & flag: result.append(flag)
	return result

func clear_roller_echo():
	if bell_kind==ROLLER:
		roller.begin(false)
		bank.clear()
	bell_roller.clear()

func clear_river_echo():
	bell_river.clear(self)
	river_echo.clear()
	lantern.clear()

func clear_alley_echo():
	if bell_alley.active or bell_kind==ALLEY:
		bell_alley.clear(self)
		wall_echo.finish(self)
	wall_echo.clear()

func clear_gale_echo():
	if bell_gale.active or bell_kind==GALE:
		bell_gale.clear(self)
		drift.clear()
	gale_echo.clear()

func clear_dock_echo():
	if bell_dock.active or bell_kind==DOCK:
		# Detach the borrowed boss before the fourth-act teardown can retire it.
		bell_dock.clear(self)
		chimes.clear()

func clear_saw_echo():
	# A completed volley may still be crossing the room after the rest ends.
	if bell_saw.active: bell_saw.clear(self)
	for i in range(shots.size()-1,-1,-1):
		if shots[i].has("saw_event"): shots.remove_at(i)

func reset_bells():
	bell_powder.clear(self)
	clear_saw_echo()
	bell_tomb.clear(self)
	clear_dock_echo()
	clear_gale_echo()
	clear_alley_echo()
	clear_river_echo()
	clear_roller_echo()
	bell_well.clear(self)
	return_stars.clear()
	if imprint.echo: imprint.begin(false)
	bell_sail.clear()
	bell_quarry.clear()
	bell_star.clear()
	bell_echo.clear()
	bell_lanes.clear()
	bell_post.clear()
	bell_index=0
	bell_kind=0
	bell_windup=0.0
	bell_roads=bell_itinerary() if wave==4 else []

func next_bell():
	return bell_roads[bell_index%bell_roads.size()] if not bell_roads.is_empty() else 0

func forest_route():
	return free_build.active and wave==0 and not trial_day and free_build.rules.roads[0][free_build.roads[0]]=="forest"

func start_wave():
	growth.begin_wave()
	night.paths.reset()
	night.forms.reset()
	night.reactions.reset()
	night.fox_return.reset()
	night.snare.reset()
	night.web.reset()
	night.hammer.reset()
	night.crossfire.reset()
	night.clash.reset()
	night.king.reset()
	night.thunder.reset()
	partner_attack.reset()
	crow_links.reset()
	wolf_links.reset()
	stag_links.reset()
	stag_notice_at=0.0
	wolf_notice_at=0.0
	fox_links.reset()
	crow_notice_at=0.0
	blade.reset()
	wind_evo.reset()
	reset_bells()
	traits=MaskTraits.new()
	bond=MaskBond.new()
	resonant_start=null
	resonance_uses=0
	weapon_contact=null
	blade_tip=null
	elements_tool=ElementTools.new()
	if hand: exchange_decks()
	other_slot=0
	other_borrowed=MaskPass.new()
	other_power=build_power(wave,other_deck)
	mask_cd=0.0
	opener_pending.fill(false)
	other_combo=0
	strikes.fill(0)
	borrowed=MaskPass.new()
	power=build_power(wave)
	hare=MoonHare.new()
	ferry.begin(ferry_enabled and not trial_day and wave==0)
	spiders.begin(forest_route())
	mill.begin(free_build.active and mill_selected and not trial_day and wave==0)
	bamboo.begin(free_build.active and bamboo_selected and not trial_day and wave==0)
	drum.begin(free_build.active and drum_selected and not trial_day and wave==0)
	plumes.begin(free_build.active and plumes_selected and not trial_day and wave==0)
	pluck.clear()
	eclipse.begin(free_build.active and eclipse_selected and not trial_day and wave==0)
	eclipse_reply.clear()
	tomb.begin(free_build.active and tomb_selected and not trial_day and wave==0)
	soul.clear()
	resin.begin(free_build.active and resin_selected and not trial_day and wave==0)
	sap.clear()
	mist.begin(free_build.active and mist_selected and not trial_day and wave==0)
	bloom.clear()
	lamp.begin(ferry.active and lamp_enabled)
	glade.begin(glade_selected and not ferry.active and not trial_day and wave==0)
	grass.clear()
	grass_wire.begin(glade.active and free_build.active and STAG in pair)
	wisp.begin(self,glade.active and wisp_enabled)
	banner_won=false
	free_card=false
	banner_until=0.0
	banner_notice=""
	crossing_notice_at=0.0
	relay_notice_at=0.0
	relay_sample.source=null
	element_notice_at=0.0
	previous_card=-1
	reserve_bait=null
	return_targets.clear()
	link_results.fill(UNPLAYED)
	fresh_link=-1
	shown_link=-1
	previous_turn=-1
	bonus_turn=-1
	net_turn=-1
	reviewed_wave=false
	throw_site=Vector2.ZERO
	link_notice=""
	loom=Loom.new()
	dash_primed=false
	dash_plus=false
	dash_cast={}
	thread_anchor=null
	thread_corner=null
	thread_owner=-1
	thread_conducted=false
	dash_owner=-1
	thread_plus=false
	trial.reset(self)
	encounter_rng.seed=hunt_seed*10+wave
	if free_build.active and not night.active:
		encounter_rng.seed+=10*(free_build.cycle*int(free_build.rules.legs_per_stage)+free_build.leg)
		waves.begin(self)
	raid={}
	raid_index=0
	tick_effects(INF)
	for group in [enemies,shots,zones,delayed,drops]:
		group.clear()
	hero = CENTER
	hand = 0
	slot = 0
	aim = Vector2.RIGHT
	look = aim
	walking = Vector2.ZERO
	manual = false
	dash = 0
	shaken = 0
	flash = 0
	impact_time = 0
	attacking = 0
	stride_distance=0.0
	moving=false
	invul = 0
	card_cd = 0
	other_card_cd=0.0
	queued_card=false
	hit_left=0.0
	hit_dir=Vector2.ZERO
	dash_cd = 0
	attack_cd = 0
	combo = 0
	buff = -1
	announcement = 0
	elapsed = 0
	next_spawn = 1
	mode = "fight"
	boss = null
	boss_enraged = false
	stage_notice = 0
	if wave == 4:
		boss = spawn(BOSS,Vector2(640,156))
		if queen:
			boss.hp=4600.0
			boss.maxhp=boss.hp
			boss.speed=91.0
			boss.cd=0.7
		if free_build.active:
			boss.hp*=waves.cycle_scale(self)*hunter.boss_scale
			boss.maxhp=boss.hp
		if trial_day:
			boss.hp+=800
			boss.maxhp=boss.hp
	elif free_build.active and free_build.leg>0:
		# Let the new formation lead the wave, before route events start.
		waves.pack(self,4,1.0)
		waves.pack(self,2+wave,1.0)
		for e in enemies: e.contact_after=hunter.opening_contact_delay
	elif wave<2:
		# A short line and an offset flank let the first volley pierce, spread or chain.
		var angle=0.32 if wave==0 else -0.57
		for offset in [Vector2(180,0),Vector2(178,36),Vector2(247,0)]:
			spawn(0,CENTER+offset.rotated(angle))
		# Stagger the flanks so sprinting away from the first pack leaves time to react.
		var flank=[Vector2(-412,-135),Vector2(-320,198),Vector2(386,-174)]
		if wave==1: flank=[Vector2(352,206),Vector2(-350,187),Vector2(-424,0),Vector2(-342,-186)]
		for offset in flank: spawn(0,CENTER+offset)
		# Leave a short steering window when walking into the initial pack.
		for e in enemies: e.contact_after=hunter.opening_contact_delay
	else:
		for i in range(6 + wave):
			spawn(0,CENTER + Vector2(395,218)*Vector2.from_angle(i*TAU/(6+wave)+0.5))
	hunt.reset(self)
	outpost.begin(road_id()==Outpost.FLAG)
	thief.begin(thief_enabled and outpost.active and not trial_day and not hunt.route)
	reed.begin(road_id()==REED)
	glint.begin(reed.active and glint_enabled)
	cave.begin(self,road_id()==CAVE)
	sail.begin(free_build.active and wave==1 and sail_selected)
	twin.begin(free_build.active and wave==1 and twin_selected)
	honey.begin(free_build.active and wave==1 and honey_selected and not trial_day)
	market.begin(free_build.active and wave==1 and market_selected and not trial_day)
	lamplight.clear()
	silent.begin(free_build.active and wave==1 and silent_selected and not trial_day)
	howl.clear()
	marsh.begin(free_build.active and wave==1 and marsh_selected and not trial_day)
	marsh_surge.clear()
	gale.begin(free_build.active and wave==1 and gale_selected and not trial_day)
	drift.clear()
	river.begin(free_build.active and wave==1 and river_selected and not trial_day)
	lantern.clear()
	shoal.begin(free_build.active and wave==1 and shoal_selected and not trial_day)
	ripple.clear()
	honey_sting.clear()
	puppet.begin(free_build.active and wave==1 and puppet_selected)
	brute.begin(cave.active and brute_enabled)
	star.begin(self,road_id()==STAR and not hunt.route)
	burrow.begin(star.active and burrow_enabled)
	relic.begin(star.active and free_build.active and wave==2)
	pendulum.begin(free_build.active and wave==3 and pendulum_selected)
	guard.begin(free_build.active and wave==3 and guard_selected)
	sling.clear()
	well.begin(free_build.active and wave==3 and well_selected and not trial_day)
	rope_span.begin(free_build.active and wave==3 and span_selected and not trial_day)
	rigging.clear()
	saw.begin(free_build.active and wave==3 and saw_selected and not trial_day)
	saw_counter.clear()
	dock.begin(free_build.active and wave==3 and dock_selected and not trial_day)
	chimes.clear()
	maw.begin(free_build.active and wave==3 and maw_selected and not trial_day)
	feast.clear()
	lake.begin(free_build.active and wave==3 and lake_selected and not trial_day)
	quarry.begin(free_build.active and wave==3 and quarry_selected)
	lance.begin(free_build.active and wave==2 and lance_selected)
	cart.begin(free_build.active and wave==2 and cart_selected)
	imprint.begin(free_build.active and wave==2 and imprint_selected and not trial_day)
	powder.begin(free_build.active and wave==2 and powder_selected and not trial_day)
	kegs.clear()
	alley.begin(free_build.active and wave==2 and alley_selected and not trial_day)
	rubble.clear()
	roller.begin(free_build.active and wave==2 and roller_selected and not trial_day)
	bank.clear()
	wire.begin(road_id()==WIRE)
	coil.begin(wire.active and coil_enabled)
	stage.begin(self,road_id() if road_id() in [1,2] else 0)
	valve.begin(valve_enabled and not trial_day and stage.id==2)
	crab.begin(shell_enabled and not trial_day and stage.id==1)
	reversal.begin(free_build.active and stage.id==stage.BRIDGE)
	tow.clear()
	tow_assist.clear()
	if night.active: night.begin(self)
	play_fx("ready")

func build_power(wave_index,order=deck,cards=collection):
	if free_build.active: return free_build.power()
	var value=1.0+mini(gems,hunter.gem_cap)*hunter.gem_power+wave_index*hunter.wave_power
	for id in order:
		if borrowed.enhanced(id,cards,bare_start()): value+=borrowed.rules.slot_power
	return value

func finish_wave():
	if plumes.active:
		plumes.begin(false)
		pluck.clear()
	if market.active:
		market.begin(false)
		lamplight.clear()
	if silent.active:
		silent.begin(false)
		howl.clear()
	if eclipse.active:
		eclipse.begin(false)
		eclipse_reply.clear()
	if rope_span.active:
		rope_span.begin(false)
		rigging.clear()
	if wave==4: clear_saw_echo()
	if saw.active:
		saw.begin(false)
		saw_counter.clear()
	if powder.active:
		powder.begin(false)
		kegs.clear()
	if marsh.active:
		marsh.begin(false)
		marsh_surge.clear()
	bell_tomb.clear(self)
	clear_dock_echo()
	if tomb.active:
		tomb.begin(false)
		soul.clear()
	if dock.active:
		dock.begin(false)
		chimes.clear()
	if free_build.active:
		win=hp>0 and wave+1==int(free_build.rules.stages)
		if win or hp<=0:
			mode="free_result"
		else:
			free_build.next_round()
			wave=free_build.stage
			hp=mini(8,hp+hunter.camp_heal)
			mode="free_menu"
		play_fx("ready" if hp>0 else "boom")
		return
	if hand: exchange_decks()
	reviewed_wave=true
	hunt.claim(self)
	gems += drops.size()
	drops.clear()
	power=build_power(wave+1)
	other_power=build_power(wave+1,other_deck)
	healed = mini(8-hp,hunter.camp_heal)
	hp += healed
	wave += 1
	# Drafts stay comparable even if the player changed the previous encounter.
	choices=Book.offers(hunt_seed,wave,pool_size,weighted_draft)
	mode = "reward"
	play_fx("ready")

func spawn(kind, pos):
	var stats=Book.balance.enemies[kind]
	var health = stats.hp * (1.0+wave*0.16 if kind<BOSS else 1.0)
	if free_build.active and not night.active and kind<BOSS: health*=waves.health_scale(self)
	var e = {"k":kind,"p":pos,"hp":health,"maxhp":health,"r":int(stats.radius),
		"speed":stats.speed*encounter_rng.randf_range(0.90,1.12)+wave*4,
		"phase":encounter_rng.randf()*TAU,"hurt":0.0,"ice":0.0,"immune":0.0,"frost":0,"burn":0.0,
		"dot":0.0,"gen":0,"mark":0.0,"stored":0.0,"mark_plus":false,"weak":0.0,
		"fire_owner":-1,"fuse_owner":-1,"lured":false,
		"cd":encounter_rng.randf_range(1.0,2.5),"windup":0.0,"charge":0.0,"dir":Vector2.ZERO,"pattern":0,"rays":[],"push":Vector2.ZERO}
	enemies.append(e)
	return e

func nearest(pos,limit=1800.0,skip=[],unmarked=false):
	var result = null
	for e in enemies:
		if e.hp<=0 or (unmarked and e.mark>0): continue
		var d = pos.distance_squared_to(e.p)
		if d < limit*limit and not e in skip:
			limit = sqrt(d)
			result = e
	return result

func fx(kind,pos,color,duration=0.2,r=0.0,to=Vector2.ZERO,angle=0.0,arc=TAU,label=""):
	var f={} if free_effects.is_empty() else free_effects.pop_back()
	f.k=kind
	f.p=pos
	f.c=color
	f.t=duration
	f.life=duration
	f.r=r
	f.to=to
	f.a=angle
	f.arc=arc
	f.text=label
	effects.append(f)

func tick_effects(dt):
	# Compact in drawing order without copying or repeatedly erasing the array.
	var live=0
	for f in effects:
		f.t-=dt
		if f.t>0:
			effects[live]=f
			live+=1
		elif free_effects.size()<MAX_FREE_EFFECTS:
			# Common fields are overwritten by fx. Remove only optional per-kind data.
			if f.k=="trail":
				f.erase("mask")
				f.erase("flip")
			elif f.k=="blade": f.erase("stroke")
			free_effects.append(f)
	effects.resize(live)

func burst(pos,col,n):
	if subtle: n=ceili(n*0.2)
	for i in n:
		fx("spark",pos,col,visual_rng.randf_range(0.14,0.38),visual_rng.randi_range(2,5),Vector2.from_angle(visual_rng.randf()*TAU)*visual_rng.randf_range(15,64))

func element_reaction(source,freeze,owner):
	var profile=elements.freeze if freeze else elements.flare
	var count=0
	var hue=HUES[CROW] if freeze else FLAME
	# Applying the secondary status also makes that target ineligible for this burst.
	for i in int(profile.count):
		var target=null
		var best=profile.reach*profile.reach
		for e in enemies:
			if e.hp<=0 or is_same(e,source): continue
			if freeze and (e.ice>0 or e.immune>0): continue
			if not freeze and e.burn>0: continue
			var d=source.p.distance_squared_to(e.p)
			if d<best:
				target=e
				best=d
		if target==null: break
		count+=1
		if freeze:
			chill(target,3,owner,false)
			fx("bolt",source.p,hue,0.18,0,target.p)
		else:
			ignite(target,0,owner,false)
			fx("fork",source.p,hue,0.32,0,target.p,1 if i%2==0 else -1)
			burst(target.p,hue,5)
			damage(target,profile.damage*power,false,owner)
	if count==0: return 0
	fx("frost_ring" if freeze else "ring",source.p,hue,0.28,profile.reach if freeze else 56)
	if elapsed>=element_notice_at:
		element_notice_at=elapsed+elements.notice_interval
		var label_text="火→冰  群冻" if freeze else "冰→火  飞焰"
		fx("reaction",source.p,hue,0.84,0,Vector2.ZERO,0,0,label_text+" × "+str(count))
		play_fx("crack" if freeze else "ember")
		impact_time=maxf(impact_time,0.033)
	return count

func ignite(e,gen=0,owner=WOLF,react=true):
	if e.hp<=0: return
	var fresh=e.burn<=0
	e.fire_owner=owner
	if fresh:
		e.dot = 0.16
		e.gen = gen
	else:
		e.gen = maxi(e.gen,gen)
	if not free_build.ranks.is_empty():
		e.burn=maxf(e.burn,night.rules.burn_duration+(growth.burn_bonus() if owner==WOLF else 0.0))
		return
	e.burn = 4.0
	if react and fresh and e.ice>0: element_reaction(e,false,owner)

func end_double_charge(e):
	e.erase("duo_order")
	e.erase("duo_at")

func interrupt_attack(e,color):
	if e.has("fire_origin"): night.fire_charge.clear(e)
	if e.has("clash_pair"):
		night.clash.cancel()
		fx("interrupt",e.p,color,0.34)
		return
	if e.has("species"):
		night.creatures.interrupt(self,e,color)
		return
	if e.has("crystal") and brute.interrupt(self,e,color): return
	if e.has("crab") and crab.interrupt(self,e,color): return
	if e.has("breed") and foes.interrupt(self,e,color): return
	if e.k>BOSS: hunt.disrupt()
	elif e.k!=1 and e.k!=2 and not e.has("slam"): return
	# Longer than the 0.26 s between wind pulses. Never shorten a spent attack's cooldown.
	e.cd=maxf(e.cd,0.45)
	if e.has("duo_order"): end_double_charge(e)
	if e.charge<=0 and e.windup<=0: return
	if e.k==2 and e.has("volley_guard"): night.crossfire.release(e)
	e.erase("arrow_archer")
	if e.get("standard",false): break_banner(e)
	e.erase("ember_owner")
	e.erase("salvo")
	if e.has("slam"): e.pattern=1
	e.windup=0.0
	e.charge=0.0
	e.rays.clear()
	e.lured=false
	fx("interrupt",e.p,color,0.34)

func chill(e,layers,owner=CROW,react=true,arrow=false):
	if e.hp<=0 or e.immune>0 or e.ice>0: return
	if not free_build.ranks.is_empty():
		var bonus=growth.arrow_slow() if arrow else null
		var duration=night.rules.slow_duration+(bonus.seconds if bonus!=null else 0)
		e.frost=1
		if owner==CROW and current()==CROW and WOLF in pair:
			# Reserve slows can extend movement penalties, never the Q window.
			var until=e.get("frost_until",0.0) if e.get("frost_turn",-1)==hand_revision else 0.0
			e.frost_turn=hand_revision
			e.frost_until=maxf(until,elapsed+duration)
		e.slow_left=maxf(e.get("slow_left",0.0),duration)
		# A weaker secondary hit must not overwrite an enhanced arrow.
		e.slow_factor=minf(e.get("slow_factor",1.0),bonus.speed_factor if bonus!=null else night.rules.slow_factor)
		return
	e.frost += layers
	if e.frost>=3:
		if owner==CROW: combo_hits[CROW]+=1
		e.frost = 0
		e.ice = 1.5
		if e.has("river_archer"): river.seal(self)
		if e.has("eel"): marsh.freeze(self)
		if e.has("ice_beast"): lake.freeze(self,e,owner)
		if e.has("quarry"): quarry.freeze(self,e,owner)
		if e.has("puppeteer"): puppet.freeze(self,e,owner)
		if e.has("lancer"): lance.break_rank(self,"冻结",owner)
		e.immune = 2.1
		interrupt_attack(e,HUES[CROW])
		burst(e.p,HUES[0],4)
		if e.has("valve") and valve.freeze(self,e,owner): return
		if react and e.burn>0: element_reaction(e,true,owner)

func fuse_target():
	return nearest(cursor if manual else hero)

func drill_kind(first,second):
	if first==BAIT: return "counter"
	if first==THROW and second==ECHO: return "crossfire"
	if first==ECHO and second==THROW: return "recall"
	if first==THROW and second==FUSE: return "wire"
	if first==PURSUIT and second==SILK: return "net"
	return Book.links.by_card[first]

func link_info(first,second):
	if first==ICE and second==FIRE: return Book.links.fire_after_freeze
	if first==FIRE and second==ICE: return Book.links.freeze_after_fire
	return Book.links[drill_kind(first,second)]

func on_wire(e,start,finish):
	var foot=start if start.is_equal_approx(finish) else Geometry2D.get_closest_point_to_segment(e.p,start,finish)
	return e.p.distance_to(foot)<=Book.links.wire.width+e.r

func light_wire(victim):
	# Save the actual landing point, even if a later throw moves the next preview.
	victim.wire=throw_site
	victim.wire_turn=previous_turn
	ignite_wire(victim.p,victim.fuse_owner)

func ignite_wire(end,owner):
	for target in enemies:
		if target.hp>0 and on_wire(target,throw_site,end):
			ignite(target,0,owner)
	fx("bolt",throw_site,GOLD,0.24,1,end)
	play_fx("ember")

func backblast(start,finish,owner):
	var blast=Book.links.wire
	var hits=0
	fx("beam",start,FLAME,0.28,blast.width,finish)
	fx("ring",finish,FLAME,0.36,blast.radius)
	fx("note",finish,GOLD,0.82,0,Vector2.ZERO,0,0,"远投回爆")
	burst(finish,FLAME,9)
	impact_time=maxf(impact_time,0.045)
	shaken=maxf(shaken,0.1)
	for target in enemies:
		if target.hp<=0: continue
		if target.p.distance_to(finish)<=blast.radius+target.r or on_wire(target,start,finish):
			damage(target,blast.damage*power,false,owner)
			hits+=1
	return hits

func arm_fuse(victim,owner,plus):
	if victim.has("valve") and valve.fuse(self,victim,owner): return true
	# A second copy can catch a transferred fuse before its timer ends.
	if victim.mark>0: explode(victim)
	if victim.hp<=0: return false
	if owner==WOLF:
		victim.fuse_start=hero
	victim.fuse_hits=0
	victim.fuse_limit=int(Book.actions.ranked_fuse_hits if ranked(FUSE) else Book.actions.fuse_hits)
	victim.mark=fuse.duration
	victim.stored=0.0
	victim.mark_plus=plus
	victim.fuse_owner=owner
	return false

# A volley counts once per marked target. Fields and borrowed attacks only add damage.
func strike_fuse(e):
	if e.mark<=0 or e.hp<=0: return
	e.fuse_hits=e.get("fuse_hits",0)+1
	if e.fuse_hits==1 and e.fuse_owner==WOLF:
		# The first weapon strike lights the wick. Its ground fire carries shots, never charges itself.
		var line=e.p-e.fuse_start
		if line.length_squared()>1:
			var z=zone("wall",e.fuse_start+line*0.5,Book.actions.wick_time)
			z.axis=line*0.5
			z.technique=Book.technique(WOLF,FUSE)
			z.mult=0.0
			fx("fireline",e.fuse_start,HUES[WOLF],0.31,20,e.p)
	if e.fuse_hits>=e.get("fuse_limit",Book.actions.fuse_hits):
		fx("note",e.p,Book.COLORS[FUSE],0.55,0,Vector2.ZERO,0,0,"提前引爆")
		explode(e)
	else:
		burst(e.p,Book.COLORS[FUSE],4)
		play_fx("pluck")

func ember_targets(center):
	var targets=[]
	for i in int(fuse.ember_count):
		var best=null
		var limit=fuse.ember_range
		for enemy in enemies:
			if enemy.hp<=0 or enemy in targets: continue
			var distance=enemy.p.distance_to(center)
			if distance>=fuse.radius+enemy.r and distance<limit:
				best=enemy
				limit=distance
		if best==null: break
		targets.append(best)
	return targets

func scatter_embers(center,amount,owner):
	var targets=ember_targets(center)
	if targets.is_empty(): return
	ember_bursts+=1
	var hit_amount=minf(amount*fuse.ember_share,fuse.ember_cap*power)
	for enemy in targets:
		if enemy.hp<=0: continue
		fx("ember",center,HUES[WOLF],0.26,0,enemy.p)
		burst(enemy.p,GOLD,4)
		# Indirect damage cannot charge another fuse or apply a new burn.
		damage(enemy,hit_amount,false,owner)
	fx("note",center,GOLD,0.48,0,Vector2.ZERO,0,0,"燃爆")
	impact_time=maxf(impact_time,0.042)
	shaken=maxf(shaken,0.10)
	play_fx("ember")

func explode(e):
	var landing=e.get("wire")
	var wire_turn=e.get("wire_turn",-1)
	e.erase("fuse_start")
	e.erase("wire_turn")
	e.erase("wire")
	var amount = e.stored*fuse.damage_share
	var extra = e.mark_plus
	var owner = e.fuse_owner
	var burning=e.burn>0
	e.mark = 0
	e.stored = 0
	e.mark_plus = false
	if extra and nearest(e.p,fuse.transfer_range,[e])==null: amount *= fuse.solo_multiplier
	fx("ring",e.p,GOLD,0.33,fuse.radius)
	burst(e.p,GOLD,13)
	play_fx("boom")
	for other in enemies:
		if other.p.distance_to(e.p)<fuse.radius+other.r:
			damage(other,amount,false,owner)
	if burning and amount>0: scatter_embers(e.p,amount,owner)
	if landing!=null and backblast(e.p,landing,owner)>0: record_link(wire_turn)
	if extra:
		var survivor=nearest(e.p,fuse.transfer_range,[e],true)
		if survivor!=null:
			arm_fuse(survivor,owner,false)
			fx("bolt",e.p,GOLD,0.24,0,survivor.p)

func damage(e,amount,direct=true,owner=-1,origin=null):
	if e.hp<=0 or amount<=0: return
	if e.has("eel") and marsh.phase=="fly": return
	if mirror!=null and e.k==BOSS: amount=mirror.absorb(amount)
	if e.k==BOSS and bell_kind==TOMB and bell_tomb.protected_by_pair(self):
		amount*=bell_tomb.rules.guard_factor
	if e.has("wirer"): amount=wire.absorb(e,amount)
	if e.has("coil"): amount=coil.absorb(e,amount)
	if e.has("lamp_moth"): amount=lamp.absorb(e,amount)
	if direct and e.get("species","")=="beetle": amount=night.creatures.shield(self,e,amount,origin)
	if e.has("panther"): amount=glade.absorb(e,amount)
	if e.has("king"): amount=night.king.absorb(self,amount)
	if e.has("crystal"): amount=brute.intercept(self,e,amount,owner,origin)
	if e.has("mirror_guard"):
		amount=guard.intercept(self,e,amount,owner,origin)
		# A reflected hit can set off a marked enemy and kill the guard first.
		if e.hp<=0 or amount<=0: return
	if e.weak>0: amount*=1.25
	if e.has("warded"): amount=hunt.intercept(self,e,amount)
	if e.has("paper_guard"):
		amount=puppet.protect(self,e,amount)
		if amount<=0: return
	# Credit the casting mask, even if it has left play. Do not count overkill.
	if owner<0: owner=current()
	dealt[owner]+=minf(amount,e.hp)
	if e.mark>0 and direct: e.stored += amount
	e.hp -= amount
	e.hurt = 0.075
	if e.hp>0: return
	if e.has("fire_origin"): night.fire_charge.clear(e)
	if is_same(e,night.creatures.runner): night.creatures.runner=null
	if e.get("species","")=="reaver": night.creatures.reaver.cancel(self,e)
	if is_same(e,night.snare.spider): night.snare.cancel(e)
	if e.has("wing_order"): night.creatures.wings.release(e)
	if is_same(e,night.creatures.heal_cut.lamp): night.creatures.heal_cut.cancel(e)
	if is_same(e,night.creatures.chime.caster): night.creatures.chime.cancel(e)
	night.creatures.sweep.trap.cancel(e)
	if e.has("clash_pair"): night.clash.cancel()
	if e.k==2 and e.has("volley_guard"): night.crossfire.release(e)
	if e.has("plume_hawk"): plumes.defeat(self,e)
	if eclipse.active: eclipse.defeat(self,e)
	if e.has("rope_cutter"): rope_span.defeat(self,e)
	if e.has("sawyer"): saw.defeat(self,e)
	if e.has("fire_rat"): powder.defeat(self,e)
	if e.has("lamp_bandit"): market.defeat(self,e)
	if e.has("blind_hound"): silent.defeat(self,e)
	if e.has("eel"): marsh.defeat(self,e)
	if e.has("tomb_slot"):
		tomb.defeat(self,e,owner)
		if e.get("tomb_copy",false):
			# The original death already paid and ran all kill triggers.
			burst(e.p,MINT,7)
			return
	if e.has("crystal"): brute.defeat(self,e)
	if e.has("wirer"): wire.defeat(self,e)
	if e.has("coil"): coil.defeat(self,e)
	if e.has("lamp_moth"): lamp.defeat(self,e)
	if e.has("panther"): glade.defeat(self,e)
	if e.has("loom_spider"): spiders.defeat(self,e)
	if e.has("kite"): mill.defeat(self,e)
	if e.has("bamboo_foe"): bamboo.defeat(self,e)
	if e.has("drummer"): drum.defeat(self,e)
	if e.has("wisp"): wisp.defeat(self,e,owner)
	if e.has("pendulum"): pendulum.defeat(self,e)
	if e.has("mirror_guard"): guard.defeat(self,e)
	if e.has("ice_beast"): lake.defeat(self,e,owner)
	if e.has("ram_beast"): alley.defeat(self,e)
	if e.has("river_archer"): river.defeat(self,e)
	if e.has("bell_striker"): dock.defeat(self,e)
	if e.has("maw_beast") or e.has("maw_food"): maw.defeat(self,e)
	if e.has("astrologer") or e.has("orbiting"): well.defeat(self,e)
	if e.has("quarry"): quarry.defeat(self,e)
	if e.has("lancer"): lance.break_rank(self,"击杀",owner)
	if e.has("fire_cart"): cart.defeat(self,e,owner)
	if e.has("oracle"): star.defeat(self,e)
	if e.has("burrow"): burrow.defeat(self,e)
	if e.has("reed_archer"): reed.defeat(self,e)
	if e.has("chime"): cave.defeat(self,e)
	if e.has("tide_archer"): sail.defeat(self,e)
	if e.has("twin_scythe"): twin.defeat(self,e)
	if e.has("beekeeper"): honey.defeat(self,e)
	if e.has("scribe"): imprint.defeat(self,e)
	# Break the tether before a frozen death can trigger an ice blast.
	if e.has("puppeteer") or e.has("paper_guard"): puppet.defeat(self,e,owner)
	if e.has("valve"): valve.defeat(self,e,owner)
	if e.has("thief"): thief.defeat(self,e)
	if e.has("hare"): hare.catch_hare(self)
	if e.get("standard",false): break_banner(e)
	if e.has("knot"):
		loom.cut(self,e,owner)
		return
	if e.k>BOSS: hunt.defeat(self)
	kills += 1
	if night.active: night.loot.drop(self,e)
	final_hits[owner]+=1
	if free_build.active: growth.death(self,e,owner)
	if e.has("shell_pair") or e.has("bat_pair"): night.creatures.end_pair_hint(self,e)
	if e.get("species","")=="bomb" and e.windup>0: night.creatures.detonate(self,e,owner)
	if e.has("breed"): foes.on_death(self,e,owner)
	burst(e.p,RED if e.k!=BOSS else GOLD,6)
	if not free_build.active: drops.append(e.p)
	if e.gen>0 and e.burn>0:
		var targets = []
		for j in 2:
			var q = nearest(e.p,230,targets)
			if q!=null:
				targets.append(q)
				ignite(q,e.gen-1,e.fire_owner)
				fx("bolt",e.p,HUES[2],0.2,0,q.p)
	if e.mark>0: explode(e)

func hit(e,base,mask,element=-1,plus=false,origin=null,weapon_shot=false,prior_fire=null):
	if e.hp<=0: return
	var hot=e.burn>0 if prior_fire==null else prior_fire
	# E and echoes share hit(), but only weapon contacts count for interception.
	if honey.active and weapon_swing and honey_sting.swing>0:
		honey_sting.contact(self,e,honey_sting.swing,pair[1-hand])
	if weapon_swing and e.has("warded") and hunt.route==1:
		hunt.lantern.contact(self,e,mask,pair[1-hand],hunt.swing)
	if alley.active and is_same(e,alley.foe) and weapon_swing and aimed_swing:
		rubble.claim(self,origin,mask,pair[1-hand])
	if e.has("lamp_bandit") and weapon_swing and aimed_swing:
		lamplight.strike(self,mask)
	if e.has("moonlit") and weapon_swing and aimed_swing:
		eclipse_reply.strike(self,mask,hero)
		if e.hp<=0: return
	if e.has("eel") and weapon_swing and aimed_swing:
		marsh_surge.strike(self,mask,hero)
	if e.has("drummer") and weapon_swing and aimed_swing:
		drum.steal(self,pair[1-hand])
	if e.has("ice_beast") and weapon_swing and aimed_swing:
		lake.contact(self,e,mask)
	if e.has("loom_spider") and weapon_swing:
		spiders.contact(self,e,mask,spiders.swing)
	if e.has("fire_cart") and (weapon_swing or weapon_shot):
		cart.touch(self,e,mask)
	if e.has("lancer") and (weapon_swing or weapon_shot):
		lance.touch(self,e,mask)
		if e.hp<=0: return
	if weapon_swing and weapon_contact==null:
		weapon_contact=e
		# Coat before damage so a lethal second slash can still shatter and scatter.
		if free_build.active and free_build.ranks.is_empty() and mask==FOX and pair[1-hand]==CROW:
			partner_attack.frost_blade(self,e)
	var trigger=borrowed.armed and borrowed.take(self,e)
	if bonus_turn>=0: record_link(bonus_turn)
	# Fire must see the frozen target before the fox blade breaks the ice.
	if element==FIRE: ignite(e,2 if plus else 0,mask)
	if e.ice>0 and (mask==FOX or (element==ICE and plus)):
		if mask==FOX: combo_hits[FOX]+=1
		if free_build.active: e.growth_ice_at=elapsed
		e.ice = 0
		var reach = 123 if element==ICE and plus and mask==FOX else 83
		fx("ring",e.p,HUES[0],0.18,reach)
		burst(e.p,WHITE,6)
		impact_time=maxf(impact_time,0.035)
		play_fx("crack")
		for other in enemies:
			if other.p.distance_to(e.p)<reach:
				damage(other,17*power,false,mask)
	if element==ICE: chill(e,1,mask)
	var critical=free_build.crit() if weapon_shot or weapon_swing else 1
	damage(e,base*critical*power,true,mask,origin)
	if critical>1: night.reactions.critical(self,e,mask,critical,hot)
	if weapon_swing: strike_fuse(e)
	if trigger:
		var swing=weapon_swing
		weapon_swing=false
		borrowed.resolve(self,e)
		weapon_swing=swing

func auto_target(p,mask):
	var t=nearest(p)
	if night.active and night.king.phase=="stun" and night.king.hold_warnings():
		return night.king.prefer(self,p,mask,t)
	if night.clash.phase=="break": return night.clash.prefer(self,p,mask,t)
	if night.active and night.creatures.fuse!=null: return night.creatures.prefer(self,p,mask,t)
	return loom.prefer(self,p,mask,t) if queen and boss!=null else t

func choose_aim():
	var target = auto_target(hero,current())
	if manual:
		if cursor.distance_to(hero)>4: aim = hero.direction_to(cursor)
	elif target!=null and target.p!=hero:
		aim = hero.direction_to(target.p)
	else: aim = look
	return target

func live_decoy():
	for z in zones:
		if z.k=="bait" and z.t>0: return z
	return null

func decoy_range(z):
	return decoy.blast_radius+decoy.radius_per_shot*z.caught

func intercept_decoy(z,start,finish):
	if z==null or z.caught>=decoy.capacity: return false
	var contact=finish if start==finish else Geometry2D.get_closest_point_to_segment(z.p,start,finish)
	if contact.distance_to(z.p)>decoy.catch_radius: return false
	catch_decoy(z,contact)
	return true

func catch_decoy(z,contact):
	z.caught+=1
	fx("bolt",contact,MINT,0.16,0,z.p)
	fx("ring",z.p,GOLD,0.19,decoy.catch_radius)
	play_fx("pluck")

func burst_decoy(z):
	if is_same(z,reserve_bait): reserve_bait=null
	zones.erase(z)
	var reach=decoy_range(z)
	var amount=(decoy.damage+z.caught*decoy.damage_per_shot)*power*rank_scale(BAIT)
	var count=0
	for e in enemies:
		if e.hp<=0 or z.p.distance_to(e.p)>reach+e.r: continue
		count+=1
		if e.k<BOSS: interrupt_attack(e,MINT)
		damage(e,amount,false,z.mask)
	fx("pulse",z.p,MINT,0.32,reach)
	burst(z.p,GOLD,10+3*z.caught)
	var note="假身炸空" if count==0 else "假身引爆 · 命中 %d"%count
	fx("note",z.p,GOLD,0.68,0,Vector2.ZERO,0,0,note)
	if count>0:
		impact_time=maxf(impact_time,0.04)
		shaken=maxf(shaken,0.09)
	play_fx("boom")

func saved_rounds():
	return reserve_bait.caught if reserve_bait!=null else 0

func return_title(card):
	return "散射" if Book.style(card)=="环" else "穿射"

# Both the guide and the hit use this bounded scratch list. Aim from the decoy,
# not the hunter. A stored round pays for one distinct target in either style.
func aim_return(card,rounds):
	return_targets.clear()
	var rules=decoy.return_fire
	var source=previous_site
	var ray=Book.style(card)=="贯"
	var target=nearest(source) if ray and not manual else null
	var mark=cursor if manual else (target.p if target!=null else source+aim)
	var dir=source.direction_to(mark) if not source.is_equal_approx(mark) else aim
	var end=source+dir*rules.line_range
	for i in rounds:
		var pick=null
		var best=INF if ray else rules.ring_range
		for e in enemies:
			if e.hp<=0 or e in return_targets: continue
			var d=source.distance_to(e.p)
			if ray:
				d=(e.p-source).dot(dir)
				if d<0 or d>rules.line_range: continue
				if absf(dir.cross(e.p-source))>rules.half_width+e.r: continue
			if d<best:
				best=d
				pick=e
		if pick==null: break
		return_targets.append(pick)
	return end

func return_fire(card,rounds):
	var rules=decoy.return_fire
	var end=aim_return(card,rounds)
	var ray=Book.style(card)=="贯"
	var color=Book.COLORS[BAIT]
	if ray: fx("beam",previous_site,color,0.29,rules.half_width,end)
	var hits=0
	for e in return_targets:
		if e.hp<=0: continue
		hits+=1
		var heated=fire_crossing(previous_site,e.p)!=null
		if heated: ignite(e,0,current())
		fx("bolt",previous_site,FLAME if heated else GOLD,0.24,1,e.p)
		burst(e.p,color,4)
		hit(e,rules.damage,current(),buff,buff_plus,previous_site)
	return_targets.clear()
	if hits>0:
		record_link(previous_turn)
		impact_time=maxf(impact_time,0.035)
		play_fx("split")
	var report=return_title(card)+"命中 %d / %d"%[hits,rounds]
	fx("reaction",previous_site,color,0.82,0,Vector2.ZERO,0,0,report)
	link_notice=CARDS[BAIT]+" → "+CARDS[card]+"    "+report

func dash_heading():
	return walking.normalized() if walking.length_squared()>0 else look

func dash_end(dir):
	return bound(hero+dir*ceilf(hunter.dash_duration*60)*hunter.dash_speed/60.0)

# Pick only the first charged post on the bounded dash. A dash commits immediately,
# before Pursuit can create another post or the player can change masks mid-flight.
func dash_post(dir):
	if dash_cd>0 or not STAG in pair: return null
	var finish=dash_end(dir)
	if hero.is_equal_approx(finish): return null
	var chosen=null
	var best=INF
	for z in zones:
		if z.k!="post" or z.t<=0 or not z.get("charged",false): continue
		var contact=Geometry2D.get_closest_point_to_segment(z.p,hero,finish)
		if contact.distance_to(z.p)>surge.trigger_radius: continue
		var d=hero.distance_squared_to(contact)
		if d<best:
			chosen=z
			best=d
	return chosen

func surge_end(p,dir):
	var length=surge.reach
	for i in 2:
		if dir[i]>0: length=minf(length,(FIELD.end[i]-p[i])/dir[i])
		elif dir[i]<0: length=minf(length,(FIELD.position[i]-p[i])/dir[i])
	return p+dir*length

func on_surge(p,finish,point,extra=0):
	var foot=p if p.is_equal_approx(finish) else Geometry2D.get_closest_point_to_segment(point,p,finish)
	return point.distance_to(foot)<=surge.half_width+extra

func surge_name(mask):
	if mask==CROW and not free_build.ranks.is_empty(): return "霜线减速"
	return SURGE_NAMES[mask]

func discharge_post(post,dir):
	post.charged=false
	var mask=current()
	var p=post.p
	var finish=surge_end(p,dir)
	var element=buff if elapsed<buff_end else -1
	fx("beam",p,HUES[mask],0.29,surge.half_width,finish)
	fx("bolt",p,HUES[STAG],0.25,1,finish)
	fx("ring",p,GOLD,0.26,surge.trigger_radius)
	fx("note",p,GOLD,0.68,0,Vector2.ZERO,0,0,surge_name(mask))
	play_fx("zap")
	if mask==FOX: deflect(p,1.0,null,dir,finish)
	var struck=[]
	var last=null
	for e in enemies:
		if e.hp<=0 or not on_surge(p,finish,e.p,e.r): continue
		struck.append(e)
		if last==null or (e.p-p).dot(dir)>(last.p-p).dot(dir): last=e
		if mask==CROW: chill(e,3,CROW)
		elif mask==WOLF: ignite(e,0,WOLF)
		hit(e,surge.damage,mask,element,buff_plus,p)
		burst(e.p,HUES[mask],4)
	if last==null: return
	impact_time=maxf(impact_time,0.04)
	shaken=maxf(shaken,0.08)
	if mask==STAG:
		for i in int(surge.jump_count):
			var next=nearest(last.p,surge.jump_range,struck)
			if next==null: break
			struck.append(next)
			combo_hits[STAG]+=1
			fx("bolt",last.p,HUES[STAG],0.22,1,next.p)
			hit(next,surge.damage*surge.jump_share,STAG,element,buff_plus,last.p)
			last=next

# Only a real weapon round may advance the pair. Resolve after the attack so that
# area hits, borrowed attacks and shatters cannot start another round.
func weapon_landed(mask,victim,origin,dir,reach=0.0,volley=null):
	if victim==null or mask!=current(): return
	if free_build.active:
		if free_build.ranks.is_empty(): partner_attack.strike(self,mask,pair[1-hand],victim,origin,dir)
		growth.strike(self,mask,victim,origin,dir)
	if bond.enabled:
		traits.strike(self,mask,blade_tip if mask==FOX and blade_tip!=null else victim,origin,dir,reach)
	if glint.ready: glint.contact(self,mask,victim,origin)
	if not bond.enabled: return
	var stored=bond.ready
	var extra=not free_build.ranks.is_empty() and night.paths.contact(self,mask,victim,origin,volley)
	if bond.strike(self,mask,victim,origin,dir,extra) and not stored:
		play_fx("ready")

func finish_resonance(start,finish):
	if start.is_equal_approx(finish): return
	if not bond.dash(self,start,finish): return
	resonance_uses+=1
	var rule=bond.combo(self)
	var kind=pair.min()*10+pair.max()
	fx("resonance",start,HUES[pair.min()],0.56,kind,finish,start.direction_to(finish).angle(),TAU,rule.name)
	# A charged dash carries the active enchantment and lights primed fuses
	# on the actual sweep only. No new weapon hits, casts or borrow charges.
	var element=buff if elapsed<buff_end else -1
	for foe in enemies:
		if foe.hp<=0 or not on_surge(start,finish,foe.p,foe.r): continue
		if element==FIRE: ignite(foe,2 if buff_plus else 0,current())
		elif element==ICE: chill(foe,1,current())
		if foe.mark>0 and foe.stored>0: explode(foe)

func do_dash():
	if dash_cd>0: return
	dash_dir=dash_heading()
	dash_owner=current()
	if dash_owner==FOX and night.paths.FIRST in growth.owned[FOX]: night.paths.dash_start(self)
	resonant_start=hero if bond.enabled and bond.ready else null
	var post=dash_post(dash_dir)
	var z=live_decoy()
	if z!=null: burst_decoy(z)
	if post!=null: discharge_post(post,dash_dir)
	if dash_primed:
		dash_primed=false
		if next_card()==SILK:
			thread_corner=hero
			fx("note",hero,MINT,0.75,0,Vector2.ZERO,0,0,"逐影留点")
		dash_cast={"mask":current(),"plus":dash_plus}
		if dash_plus: pursuit_entry(current(),Book.actions.double_power)
	dash = hunter.dash_duration
	dash_cd = hunter.dash_cooldown/free_build.dash_haste()
	invul = maxf(invul,hunter.dash_invulnerability)
	play_fx("dash")

func pursuit_entry(mask,mult):
	choose_aim()
	# Resolve at the actual bounded endpoint, including a pillar under the player.
	entry(mask,hero,aim,hero,mult,PURSUIT)
	fx("ring",hero,Book.COLORS[PURSUIT],0.28,76)
	burst(hero,Book.COLORS[PURSUIT],8)
	play_fx("pursuit")
	pursuit_casts+=1

# Only a strand that crosses the span can ground it. The filled area of
# a triangular net and a wire running parallel to the silk do not count.
func silk_crosses_wire(a,b):
	if a.is_equal_approx(b): return false
	var line=wire.b-wire.a
	if line.cross(a-wire.a)*line.cross(b-wire.a)>=0: return false
	return Geometry2D.segment_intersects_segment(a,b,wire.a,wire.b)!=null

func wire_thread_ready():
	if thread_anchor==null or thread_owner<0 or thread_conducted: return false
	if silk_crosses_wire(thread_anchor,hero): return true
	return thread_corner!=null and (silk_crosses_wire(thread_corner,hero) or silk_crosses_wire(thread_corner,thread_anchor))

func ground_wire():
	if not wire_thread_ready(): return -1
	thread_conducted=true
	return thread_owner

func wire_post(a,b):
	var best=null
	var distance=wire.rules.relay.reach
	for z in zones:
		if z.t<=0 or not is_relay(z): continue
		var d=z.p.distance_to(Geometry2D.get_closest_point_to_segment(z.p,a,b))
		if d<=distance and (best==null or d<distance):
			best=z
			distance=d
	return best

# Conduct through one nearby post or Stag decoy without consuming the
# dash charge. A single off-line enemy can be hit, with no further jumps.
func relay_wire(a,b,owner,targets):
	var post=wire_post(a,b)
	if post==null: return
	var victim=null
	var reach=wire.rules.relay.jump
	for e in enemies:
		if e.hp<=0 or e.k>=BOSS or e.has("wirer") or e in targets: continue
		var distance=e.p.distance_to(post.p)
		if distance>=reach: continue
		var foot=Geometry2D.get_closest_point_to_segment(e.p,a,b)
		if e.p.distance_to(foot)<=wire.rules.half_width+e.r: continue
		victim=e
		reach=distance
	if victim==null: return
	var contact=Geometry2D.get_closest_point_to_segment(post.p,a,b)
	fx("bolt",contact,HUES[STAG],0.24,1,post.p)
	fx("bolt",post.p,HUES[STAG],0.29,1,victim.p)
	fx("ring",post.p,HUES[STAG],0.28,37)
	fx("note",post.p+Vector2.DOWN*54,HUES[STAG],0.62,0,Vector2.ZERO,0,0,"鸣鹿接力")
	damage(victim,wire.rules.relay.damage,false,owner)

func touches_silk(e,a,b):
	var foot=a if a.distance_squared_to(b)<0.001 else Geometry2D.get_closest_point_to_segment(e.p,a,b)
	return e.p.distance_squared_to(foot)<=pow(silk.width+e.r,2)

func on_thread(e):
	if thread_anchor==null: return false
	if touches_silk(e,thread_anchor,hero): return true
	if thread_corner==null: return false
	if touches_silk(e,thread_corner,hero) or touches_silk(e,thread_corner,thread_anchor): return true
	# Strict half-planes exclude the extension of a collapsed, straight net.
	var a=(thread_anchor-thread_corner).cross(e.p-thread_corner)
	var b=(hero-thread_anchor).cross(e.p-thread_anchor)
	var c=(thread_corner-hero).cross(e.p-hero)
	return (a>0 and b>0 and c>0) or (a<0 and b<0 and c<0)

func silk_center():
	if thread_corner==null: return (thread_anchor+hero)*0.5
	return (thread_corner+thread_anchor+hero)/3.0

func reap_thread():
	var middle=silk_center()
	var hue=Book.COLORS[SILK]
	var before=thread_hits
	fx("sever",thread_anchor,hue,0.32,silk.width,hero)
	if thread_corner!=null:
		fx("sever",thread_corner,MINT,0.32,silk.width,thread_anchor)
		fx("sever",thread_corner,MINT,0.32,silk.width,hero)
		fx("ring",middle,GOLD,0.27,72)
	play_fx("silk")
	for e in enemies:
		if e.hp<=0 or not on_thread(e): continue
		thread_hits+=1
		burst(e.p,hue,4)
		damage(e,silk.damage*power*rank_scale(SILK),true,thread_owner)
		if thread_plus and e.k!=BOSS and not e.has("knot") and not fixed_caster(e) and not brute.anchored(e) and e.hp>0:
			interrupt_attack(e,hue)
			fx("bolt",e.p,hue,0.17,0,middle)
			e.push=Vector2.ZERO
			e.p=middle+(e.p-middle).limit_length(34)
	if thread_hits>before:
		if thread_corner!=null: record_link(net_turn)
		var title="收网" if thread_corner!=null else "牵丝"
		fx("note",middle,hue,0.62,0,Vector2.ZERO,0,0,title+" × %d"%(thread_hits-before))
	thread_anchor=null
	thread_corner=null
	net_turn=-1

func cooldown():
	return cooldown_for(deck.size())

func cooldown_for(slots):
	if free_build.active: return hunter.cast_cooldowns[1]*free_build.cooldown()
	return hunter.cast_cooldowns[slots]

func cast_point(mask,card,mark):
	var reach=495 if mask==STAG and card==THROW else 300
	return bound(hero+(mark-hero).limit_length(reach))

func aimed_point(card,near):
	var mark=cursor if manual else (near.p if near!=null else hero+aim*140)
	return cast_point(current(),card,mark)

func reed_cast_point():
	if next_card()==WIND: return wind_center()
	return aimed_point(next_card(),auto_target(hero,current()) if not manual else null)

func wind_on_star():
	return star.active and star.phase=="lock" and hero.distance_to(star.p)<=WIND_REACH

# Only a real cast redirects a buried target. Both ends must be within reach.
func can_drag_burrow():
	return burrow.active and burrow.star_first(self) and not burrow.aligned and wind_on_star() and hero.distance_to(burrow.p)<=WIND_REACH

func wind_on_imprint():
	if imprint.phase!="lock": return false
	var s=imprint.shape
	return hero.distance_to(s.origin)<=WIND_REACH and not s.contains(hero,PLAYER_RADIUS)

func wind_center(snap_to_site=true):
	if snap_to_site and rigging.in_reach(self): return rope_span.rect.get_center()
	if snap_to_site and alley.active and rubble.in_reach(self): return alley.gap
	if snap_to_site and wind_on_star(): return star.p
	if snap_to_site and wind_on_imprint(): return imprint.shape.origin
	return bound(hero+aim*86)

func fire_wall(origin,dir,card,active_cast=false):
	var move=Book.technique(WOLF,card)
	if active_cast and uses_night_web() and card<0 and not manual:
		var mouse=night.creatures.runner
		var feather=night.fire_guard.facing(self,Vector2.ZERO)
		if feather!=Vector2.ZERO:
			dir=feather
		elif mouse!=null and mouse.mouse_turned and not mouse.mouse_blocked and night.creatures.mouse.available(self,mouse):
			dir=_edge_wall_facing(origin,dir,card,move,mouse.lock)
		else:
			var incoming=night.fire_charge.incoming(self)
			if incoming!=null:
				# Leave a stretch of the rush clear for carrying embers.
				# Never throw the wall beyond an approaching runner.
				dir=-incoming.dir
				var offset=clampf((incoming.p-origin).dot(dir),0.0,night.fire_charge.rules.offset)
				origin+=dir*(offset-move.offset)
			elif night.web.active(self) and (night.web.contains(hero) or night.web.has_fuel(self)):
				dir=_edge_wall_facing(origin,dir,card,move,night.web.p,true)
	return _wall_segment(origin,dir,card,move)

func _wall_segment(origin,dir,card,move):
	var axis=(dir if Book.style(card)=="贯" else dir.orthogonal())*move.half_length
	var center=origin if card==THROW else origin+dir*move.offset
	return [center.clamp(FIELD.position+axis.abs(),FIELD.end-axis.abs()),axis]

func _wall_reaches(wall,point,silk):
	if silk: return night.web.touch(self,wall[0],wall[1])!=null
	return grass.overlaps(self,point,wall[0],wall[1])

func _edge_wall_facing(origin,original,card,move,point,silk=false):
	var delta=point-origin
	if delta==Vector2.ZERO: return original
	var wall=_wall_segment(origin,original,card,move)
	if _wall_reaches(wall,point,silk): return original
	# Project the patch onto the wall. Beyond the end of the segment,
	# rotate the nearer tip toward it instead of extending the wall.
	var angle=minf(acos(minf(1,move.offset/delta.length())),atan2(move.half_length,move.offset))
	var axis=delta.normalized()
	if axis.cross(original)<0: angle=-angle
	for turn in [angle,-angle]:
		var facing=axis.rotated(turn)
		wall=_wall_segment(origin,facing,card,move)
		if _wall_reaches(wall,point,silk): return facing
	return original

# Use the wolf's own clock, card and target, including when previewing a
# switch. This query must never change the hunter's aim or spend the web.
func web_cast_contact():
	if not night.web.active(self) or WOLF not in pair: return null
	var reserve=current()!=WOLF
	if reserve and (mask_cd>0 or other_card_cd>0): return null
	if not reserve and card_cd>0: return null
	if not night.web.contains(hero) and not night.web.has_fuel(self): return null
	var card=next_card()
	if reserve: card=-1 if other_deck.is_empty() else collection[other_deck[other_slot]]
	var near=auto_target(hero,WOLF) if not manual else null
	var dir=aim
	if manual:
		if cursor.distance_to(hero)>4: dir=hero.direction_to(cursor)
	else:
		dir=hero.direction_to(near.p) if near!=null and near.p!=hero else look
	var origin=hero
	if card==THROW:
		var mark=cursor if manual else (near.p if near!=null else hero+dir*140)
		origin=cast_point(WOLF,card,mark)
	var wall=fire_wall(origin,dir,card,true)
	return night.web.touch(self,wall[0],wall[1])

func card_tip(card):
	if card==FUSE and ranked(card): return "首枪铺火线，两轮普攻引爆" if current()==WOLF else "普攻 2 次早爆，或等 3 秒"
	if card==FUSE and current()==WOLF: return "首枪铺火线，三轮普攻引爆"
	if card==SHADE and current()==CROW: return "冻住近敌，走出蓝圈和搭档夹击"
	if card==FIRE and current() in [FOX,STAG]: return "走出火路烫怪，普攻点燃敌人"
	if card==BAIT and current()==STAG: return "远置假身吸弹，雷杖可借它接力"
	if card==BAIT and current()==WOLF: return "假身吸弹，冲刺炸或等它化墙"
	return Book.TIPS[card]

func rank_scale(card):
	return Book.techniques.duplicate_multiplier if ranked(card) else 1.0

func ranked(card):
	if free_build.active: return false
	return collection.count(card)>=2

func in_technique(move,origin,dir,p,extra=0):
	var d=origin.distance_to(p)
	return d<=move.radius+extra and (not move.has("half_angle") or d<24 or origin.direction_to(p).dot(dir)>=cos(move.half_angle))

func request_card():
	if card_cd<=0: cast_card()
	elif card_cd<=BUFFER: queued_card=true

# A card only passes its effect to the next actual card. Replays call entry directly.
func link_site(mask,card,point):
	if card==WIND and wind_on_star(): return star.p
	if card==WIND and wind_on_imprint(): return imprint.shape.origin
	if card==THROW or mask==STAG: return point
	return wind_center(false)

func rear_site():
	return bound(hero-aim*Book.links.rear.offset)

func extra_cast(kind):
	if kind=="crossfire":
		return [throw_site,throw_site.direction_to(hero) if not throw_site.is_equal_approx(hero) else -aim]
	if kind=="rear": return [rear_site(),-aim]
	var t=nearest(previous_site)
	var facing=previous_site.direction_to(t.p) if t!=null and t.p!=previous_site else aim
	return [previous_site,facing]

func record_link(turn):
	if turn<0 or link_results[turn]==LANDED: return
	link_results[turn]=LANDED
	if shown_link==turn: fresh_link=turn

func recallable(e,landing):
	return e.hp>0 and e.k<BOSS and not e.has("hare") and not fixed_caster(e) and not brute.anchored(e) and not e.has("knot") and e.p.distance_to(landing)<=Book.links.recall.radius

func resolve_recall(z):
	var rules=Book.links.recall
	var home=z.home
	var color=Book.COLORS[ECHO]
	var moved=0
	for e in enemies:
		if not recallable(e,z.p): continue
		interrupt_attack(e,color)
		e.push=Vector2.ZERO
		var dest=bound(home+(e.p-z.p).limit_length(rules.spread))
		fx("bolt",e.p,color,0.25,1,dest)
		e.p=dest
		moved+=1
	if moved>0:
		record_link(z.link_turn)
		impact_time=maxf(impact_time,0.04)
		fx("note",home,color,0.73,0,Vector2.ZERO,0,0,"回收 × "+str(moved))
	fx("ring",home,color,0.33,rules.radius)
	play_fx("weave")
	# A single bonus ring owned by the thrower, even if a free switch followed.
	entry(z.mask,home,z.axis,home,rules.power,THROW)

func apply_link(card,point,wired=false,rounds=0):
	link_notice=""
	if previous_card<0: return
	if previous_turn>=0 and link_results[previous_turn]==UNPLAYED:
		link_results[previous_turn]=ATTEMPTED
	var kind=drill_kind(previous_card,card)
	var effect=Book.links[kind]
	var site=link_site(current(),card,point)
	link_notice=CARDS[previous_card]+" → "+CARDS[card]+"    "+link_info(previous_card,card).hint
	if rounds>0: return_fire(card,rounds)
	if previous_card==THROW and card==FUSE and not wired:
		link_notice="远投 → 引信    无目标，仅身后补招"
	if previous_card==PURSUIT and card==SILK:
		net_turn=previous_turn
		link_notice="逐影 → 牵丝    侧移围怪，再出牌收网" if thread_corner!=null else "未冲刺，保留直线牵丝与原地补招"
	match kind:
		"recall":
			var gate=zone("recall",point,effect.delay+1.0)
			gate.cd=effect.delay
			gate.mask=current()
			gate.home=previous_site
			gate.axis=aim
			gate.link_turn=previous_turn
			play_fx("pursuit")
		"pull":
			if pull(site,site,effect.radius): record_link(previous_turn)
			play_fx("weave")
		"freeze":
			fx("frost_ring",site,HUES[CROW],0.36,effect.radius)
			for e in enemies:
				if e.hp>0 and site.distance_to(e.p)<effect.radius and e.ice<=0 and e.immune<=0:
					chill(e,3,current())
					record_link(previous_turn)
			play_fx("frost")
		"blast":
			var bomb=zone("blast",site,effect.delay+1.0)
			bomb.mask=current()
			bomb.link_turn=previous_turn
			bomb.cd=effect.delay
			for e in enemies:
				if e.hp>0 and site.distance_to(e.p)<effect.radius: ignite(e,0,current())
		"shadow","rear","crossfire","net","wire","counter":
			var secondary=kind in ["net","wire"]
			var base_kind=Book.links.by_card[previous_card] if secondary or kind=="counter" else kind
			var cast=extra_cast(base_kind)
			effect=Book.links[base_kind]
			var source=cast[0]
			fx("bolt",hero,GOLD,0.23,0,source)
			if rounds==0: fx("note",source,GOLD,0.68,0,Vector2.ZERO,0,0,effect.label)
			# A special pair must land its own return blast or net, not the fallback strike.
			if not secondary: bonus_turn=previous_turn
			entry(current(),source,cast[1],source,effect.power,card,buff,buff_plus)
			bonus_turn=-1
			play_fx("pursuit")

func tower_cut_site():
	if not night.active or current()!=STAG or card_cd>0: return null
	return night.thunder.cut_site(self)

func cast_card():
	if card_cd>0: return
	if not free_build.ranks.is_empty(): night.paths.cast(self,current())
	# Capture the reserve on the committed E, before the main skill hits.
	if roller.phase=="stun": bank.launch(self,true)
	if well.phase=="open": sling.cast(self)
	if drum.active: drum.cast(self)
	if mill.active: mill.cast(self)
	if sail.active: sail.brace(self,pair[1-hand])
	if twin.active: twin.cast(self)
	if bell_kind==SAIL: bell_sail.brace(self,pair[1-hand])
	fresh_link=-1
	var card=next_card()
	var has_card=card>=0
	shown_link=previous_turn if has_card else -1
	# A kill by this cast awards the NEXT two cards, including a thread kill.
	var duet=hare.charges>0
	hare.joint_cast=duet
	if duet: hare.charges-=1
	if banner_won: banner_until=0
	queued_card=false
	if free_build.active and free_build.links[hand]==ECHO and thief.foe!=null:
		thief.cast(self,ECHO,hero)
	if has_card:
		dash_primed=false
		if card==ECHO and thief.foe!=null: thief.cast(self,card,hero)
		if thread_anchor!=null: reap_thread()
	var target = choose_aim()
	var old=pair[1-hand]
	var turn=hand*4+slot
	var id=deck[slot] if has_card else -1
	# A cross-mask link still resolves. Only credit a rehearsed seam if the cards match.
	if has_card and previous_turn>=0 and int(previous_turn/4)!=hand:
		var expected=other_deck[(previous_turn%4+1)%other_deck.size()]
		if collection[expected]!=collection[id]:
			previous_turn=-1
			shown_link=-1
	var plus=has_card and id==awake
	if free_build.active: plus=free_build.tier(hand)>=3 and card in [BAIT,FUSE]
	var rounds=0
	# A standalone skill leaves the other mask's queued card effects intact.
	if has_card:
		opener_pending[current()]=not opener_name(current(),card).is_empty()
		if not free_build.active: borrowed.begin(self,old,id)
		rounds=saved_rounds()
		if rounds>0: zones.erase(reserve_bait)
		reserve_bait=null
		slot=(slot+1)%deck.size()
	var tower_site=tower_cut_site() if not has_card else null
	card_cd = 0.0 if free_card else cooldown()
	if free_card and banner_until>elapsed: banner_notice="破旗停射    /    再按 E 追击"
	free_card=false
	swaps += 1
	combo = 0
	attack_cd = 0.1
	attacking=0.0
	last_card=Book.action_name(current(),card)
	if not has_card and not free_build.ranks.is_empty(): last_card=night.rules.weapons[current()].skill
	if has_card: last_card+=" · "+CARDS[card]+("Ⅱ" if ranked(card) else "")+(" ✦" if plus else "")
	if duet: last_card=Book.technique(old,card).name+" + "+last_card
	announcement = 1.05
	var point=aimed_point(card,target)
	# Capture the aim before a returning lantern can kill the selected foe.
	# Resolve it before a gust moves enemies off the previewed lines.
	if hunt.route==1 and hunt.lantern.count>0: hunt.lantern.cast(self)
	buff = card if card in [FIRE,ICE] else -1
	buff_plus = plus
	buff_end = elapsed + ElementTools.rules.duration*rank_scale(card)
	var origin = hero if tower_site==null else tower_site
	var dir = aim
	var wired=false
	var destination=hero
	# Cast onto a live rope or cut a fresh knot, never both with one E.
	if tow.active: tow_assist.cast(self,card,point)
	if bell_kind==WELL:
		if bell_well.phase=="rain" and card==WIND: bell_well.gather(self)
		elif bell_well.phase=="open": return_stars.cast(self)
	if reversal.valid():
		if card==WIND: reversal.cut(self,hero,hero,WIND_REACH,current(),"聚风")
		elif card==THROW: reversal.cut(self,point,point,0,current(),"远投")
	# Commit before the mask technique can parry the same flying arrow.
	# Use the resolved point, not the cursor beyond maximum throw range.
	if reed.active and card in [WIND,THROW]:
		reed.route(self,card,wind_center() if card==WIND else point,current())
	if bell_kind==TOMB and card==THROW: soul.reel(self,point)
	if dock.active: chimes.cast(self,card,point)
	if saw.active: saw_counter.cast(self,card,point)
	if powder.active: kegs.reserve(self,card,point)
	if bell_kind==POWDER: kick.cast(self,card,point)
	if market.active: lamplight.cast(self,card,point)
	if silent.active: howl.cast(self,card,point)
	if marsh.active: marsh_surge.cast(self,card,point)
	if gale.active: drift.cast(self,card,point)
	if river.active or bell_kind==RIVER: lantern.cast(self)
	if shoal.active and card in [WIND,THROW]: ripple.cast(self,card,point)
	if crab.active: crab.cast(self,current(),card)
	if card==THROW and thief.foe!=null: thief.cast(self,card,point)
	# Echoes and wind pulses must not launch the stone a second time.
	if (quarry.active or bell_kind==QUARRY) and card in [WIND,THROW]:
		var stone=quarry if quarry.active else bell_quarry
		stone.cast(self,card,hero if card==WIND else point,current())
	match card:
		FIRE,ICE:
			elements_tool.cast(self,card,plus)
		PURSUIT:
			dash_primed=true
			dash_plus=plus
		SILK:
			thread_anchor=hero
			thread_owner=current()
			thread_conducted=false
			thread_plus=plus
		WIND:
			var center = wind_center()
			destination=center
			if honey.active: honey.gust(self,hero,WIND_REACH,pair[1-hand])
			var line_up=bell_kind==TOMB and soul.in_gust(self)
			pull(center,hero)
			if rigging.in_reach(self): rigging.gather(self)
			if line_up:
				dir=soul.line_up(self)
				center=hero+dir*soul.rules.gather
				destination=center
			if alley.active and rubble.in_reach(self): rubble.gust(self)
			if can_drag_burrow(): burrow.drag(self,center)
			# Only the real card can return bullets. Pull pulses and repeat casts cannot.
			wind_counter.resolve(self)
			if free_build.active and wind_evo.launch(self,center,dir):
				elements_tool.gust_active=false
			if plus: zone("wind",center,1.5).mask=current()
		THROW:
			origin = point
			destination=point
			throw_site=origin
			# Resolve the fall before the mask skill can kill the trapped pack.
			if rope_span.active: rigging.throw_at(self,point)
			if pendulum.active: pendulum.cut(self,point,point,0.0,current(),"远投")
			if current()==STAG:
				fx("bolt",hero,HUES[3],0.25,0,origin)
				for e in enemies:
					if Geometry2D.get_closest_point_to_segment(e.p,hero,origin).distance_to(e.p)<e.r+10: hit(e,15,STAG,-1,false,hero)
			if plus: entry(current(),hero,dir,hero,0.7,card)
		ECHO:
			for t in ([0.5,1.0] if plus else [0.5]):
				delayed.append([elapsed+t,current(),hero,dir,point,card])
		SHADE:
			var z = zone("shade",hero,shade_rules.lifetime)
			z.mask = old
			z.anchor=hero
			z.partner=current()
			z.armed=true
			z.follow = plus
			z.facing = dir
			z.attack_at = -1.0
			if current()==CROW and target!=null and hero.distance_to(target.p)<=Book.technique(CROW,SHADE).radius:
				fx("bolt",hero,HUES[CROW],0.24,0,target.p)
				chill(target,3,CROW)
		BAIT:
			destination=point if current()==STAG else hero
			var bait=zone("bait",destination,decoy.lifetime)
			reserve_bait=bait
			bait.caught=0
			bait.mask=current()
			bait.axis=dir
			bait.plus=plus
			if silent.active: howl.keep_bait(self,bait)
			# The awakened aftercast and next-card shadow outlive early detonation.
			if plus: delayed.append([elapsed+decoy.lifetime,current(),hero,dir,point,card])
		FUSE:
			var victim=fuse_target()
			if victim!=null:
				destination=victim.p
				var cut=arm_fuse(victim,current(),plus)
				if previous_card==THROW and (cut or victim.mark>0):
					wired=true
					if cut:
						# No surviving mark will call explode, so complete the wire now.
						ignite_wire(destination,current())
						if backblast(destination,throw_site,current())>0: record_link(previous_turn)
					else: light_wire(victim)
			else: fx("note",hero,Book.COLORS[FUSE],0.65,0,Vector2.ZERO,0,0,"没有标记目标")
	# The moving gust replaces the stationary wind sprite, including during lock-on.
	var moving_gust=card==WIND and wind_evo.kind==wind_evo.DRAGON and free_build.wind[hand]==2
	if has_card and Book.actions.duration[card]>0 and not moving_gust:
		fx("card_art",destination if card==BAIT else hero,Book.COLORS[card],Book.actions.duration[card],card,destination,dir.angle(),TAU,str(current()))
	if not has_card: fx("ring",hero,HUES[current()],0.25,65)
	var instant=free_build.active or Book.instant(card) or duet
	if instant and current()==FOX:
		swing_dir=dir
		attacking=SWING_TIME
	if trial_day: trial.on_card(self)
	if has_card and not free_build.active: apply_link(card,point,wired,rounds)
	else: link_notice=""
	if rounds>0:
		# Preserve the shot count in the announcement, including a late wall/post hit.
		shown_link=-1
		fresh_link=-1
	if duet:
		hare.until=0
		fx("duet",hero,GOLD,0.62,old,Vector2.ZERO,current())
		if old==CROW: entry(old,origin,dir,point,hare.config.entry_share,card,buff,plus)
	if kiln.safe: kiln.relay(self)
	if bell_forge.safe: bell_forge.relay(self)
	if plumes.active and card<0: pluck.cast(self)
	if eclipse.active and card<0: eclipse_reply.cast(self)
	if tomb.active and card<0:
		var snare=soul.cast(self)
		if snare!=null:
			dir=hero.direction_to(snare)
			if current()==STAG: point=snare
	if resin.active and card<0: sap.cast(self)
	if mist.active and card<0: bloom.cast(self)
	if bamboo.active and card<0: BambooStrike.echo(self,point)
	if instant: entry(current(),origin,dir,origin if card==THROW else point,0.7 if plus and card==THROW else 1.0,card,buff,plus,true)
	if instant and current()==STAG and grass_wire.active:
		var patch=grass_conduit(origin if not free_build.ranks.is_empty() else point)
		if patch>=0: grass_wire.charge(self,patch)
	if duet and old!=CROW: entry(old,origin,dir,point,hare.config.entry_share,card,buff,plus)
	# Reaping a thread can defeat the hare before this cast starts its cooldown.
	if not duet and hare.charges>0: card_cd=0
	if has_card and not free_build.active:
		previous_card=card
		previous_turn=turn
		previous_site=destination if card==BAIT else hero
	if instant:
		shaken = 0.11
		impact_time = maxf(impact_time,0.045)
		play_fx(["frost","slash","gun","zap"][current()])
	play_fx(Book.actions.sound[card] if has_card else "swap")
	if free_build.active:
		free_build.cast(self,current(),card,origin,dir,point)
		if powder.active: kegs.commit(self)
		if cave.active: cave.release(self,current(),dir)
		reserve_bait=null

func pull(center,origin,radius=WIND_REACH,mask=-1):
	var affected=ferry.active and ferry.pull(self,center,origin,radius)
	if puppet.active and puppet.gust(self,origin,radius,mask): affected=true
	if crab.active and crab.pull(self,center,origin,radius): affected=true
	if wisp.foe!=null and wisp.pull(self,center,origin,radius,current() if mask<0 else mask): affected=true
	fx("pull",origin,MINT,0.25,radius,center)
	for e in enemies:
		if e.has("wisp"): continue
		if e.hp>0 and e.p.distance_to(origin)<radius:
			affected=true
			if e.has("maw_food"): feast.snatch(self,e)
			if e.has("fire_cart"):
				cart.gust(self,e,mask)
				continue
			if e.has("lancer"):
				lance.break_rank(self,"聚风",mask)
				if e.hp<=0: continue
			if e.k==BOSS or e.has("knot") or fixed_caster(e) or brute.anchored(e): e.weak=maxf(e.weak,1.0)
			else:
				interrupt_attack(e,MINT)
				fx("bolt",e.p,MINT,0.16,0,center)
				e.p = center + (e.p-center).limit_length(26)
	return affected

func zone(kind,p,time):
	var z = {"k":kind,"p":p,"t":time,"cd":0.0,"mask":0,"follow":false,"combo":0,"axis":Vector2.ZERO,
		"mult":1.0,"element":-1,"plus":false,"until":elapsed+3,"seen":[]}
	zones.append(z)
	return z

func entry(mask,origin,dir,point,mult,card=WIND,element=-1,plus=false,cast_by_player=false):
	var move=Book.technique(mask,card)
	var wide=Book.style(card)=="环"
	if ranked(card): mult*=Book.techniques.duplicate_multiplier
	if not free_build.ranks.is_empty():
		mult*=night.rules.skill_scale[mask]
		if mask==STAG:
			night.thunder.cast(self,origin,mult)
			if uses_night_arrows() and night.creatures.heal_cut.lamp!=null:
				night.creatures.heal_cut.cross(self,hero)
			return
	match mask:
		CROW:
			if glade.active and free_build.active and wide: grass.ring(self,origin,move.radius)
			if burrow.phase=="lock" and in_technique(move,origin,dir,burrow.p): burrow.seal(self)
			if wide: fx("frost_ring",origin,HUES[0],0.32,move.radius)
			else:
				fx("fan",origin,HUES[0],0.25,move.radius,Vector2.ZERO,dir.angle(),2*move.half_angle)
				for i in range(-4,5):
					fx("bolt",origin,HUES[0],0.19,0,origin+dir.rotated(i*move.half_angle/4)*move.radius)
			for e in enemies:
				if e.hp>0 and in_technique(move,origin,dir,e.p):
					chill(e,3)
					hit(e,move.damage*mult,mask,element,plus,origin)
					if cast_by_player and wide and night.active and is_same(e,night.creatures.fuse):
						night.creatures.delay_fuse(self,e)
		FOX:
			deflect(origin,mult,move,dir,null,cast_by_player and current()==FOX)
			slash(origin,dir,move.radius,TAU if wide else 2*move.half_angle,move.damage*mult,element,plus)
			# Resolve the slash with the pounce's original damage reduction.
			# The same technique can also be fired by echoes and reserves.
			if cast_by_player and wide and night.active and current()==FOX and origin==hero and card!=THROW:
				glade.fox_cast(self,origin,move.radius)
		WOLF,STAG:
			var z
			if mask==WOLF:
				var wall=fire_wall(origin,dir,card,cast_by_player)
				z = zone("wall",wall[0],6.0)
				z.axis = wall[1]
				if cast_by_player and uses_night_web():
					z.feather_guard=true
					z.mouse_wall=true
					z.charge_wall=true
					night.web.burn(self,z)
				# A passive fire road shares this hitbox but must leave a dash possible.
				if cast_by_player and hunt.route==2 and free_build.active:
					z.briar_wall=true
					z.briar_partner=pair[1-hand]
					if hunt.can_cut(): hunt.catch_wall(self)
				if cast_by_player and lake.active:
					z.mask=mask
					z.lake_wall=true
				if cast_by_player and ferry.active and free_build.active: z.lamp_wall=true
				fx("fireline",z.p-z.axis,HUES[WOLF],0.31,20,z.p+z.axis)
			else:
				var posts = zones.filter(func(a): return a.k=="post")
				if posts.size()>=3: zones.erase(posts.front())
				z = zone("post",bound(point),8)
				z.charged=true
				fx("bolt",z.p-Vector2(0,200),HUES[3],0.28,0,z.p)
			if resin.active and cast_by_player and card<0 and resin.phase in ["warn","pour","settle"]:
				z.sap_event=resin.index
				z.mask=mask
				z.sap_partner=pair[1-hand]
			if mist.active and cast_by_player and card<0:
				z.mask=mask
				z.mist_partner=pair[1-hand]
			z.technique=move
			if bonus_turn>=0: z.link_turn=bonus_turn
			z.pulse=wide and mask==STAG
			z.mult = mult
			z.element = element
			z.plus = plus

func uses_night_web() -> bool:
	return night.active

func can_lay_web() -> bool:
	return night.active and elapsed>=night.web.rules.start

func uses_night_arrows() -> bool:
	return night.active

func returnable_arrow(b):
	return uses_night_arrows() and glade.active and b.has("ember_owner") and b.v!=Vector2.ZERO and not b.has("gold_tail") and not b.has("wing_source") and not b.has("reaver")

func deflect(origin,mult,move=null,dir=Vector2.RIGHT,beam_end=null,active_fox=false):
	if move==null: move=Book.technique(FOX,WIND)
	if reed.active: reed.parry(self,origin,dir,move,beam_end)
	if cave.active: cave.parry(self,origin,dir,move,beam_end)
	# Resolve at the slash site. A thrown or echoed blade protects that location.
	var count=0
	var returned=0
	for b in shots.duplicate():
		if b.mask!=-1 or b.t<=0: continue
		if beam_end!=null:
			if not on_surge(origin,beam_end,b.p): continue
		elif not in_technique(move,origin,dir,b.p): continue
		b.t=0
		shots.erase(b)
		if b.get("gold_tail",false): reward_banner("弹反齐射")
		count+=1
		parries+=1
		fx("ring",b.p,WHITE,0.16,23)
		if b.has("heavy_coil"):
			coil_round.reflect(self,b)
			continue
		if count<=3:
			var reflected=16.0*power*mult
			if b.has("reaver"):
				night.creatures.reaver.reflect(self,b,reflected)
				continue
			if b.has("wing_source") and night.creatures.wings.reflect(self,b,reflected): continue
			if active_fox and returnable_arrow(b):
				if night.fox_return.launch(self,b,reflected): returned+=1
				continue
			var target=lamp.foe if b.has("lamp_spark") and lamp.foe!=null else nearest(b.p,550)
			if target!=null:
				fx("bolt",b.p,GOLD,0.18,0,target.p)
				damage(target,reflected,true,FOX)
	if count>0:
		impact_time=maxf(impact_time,0.055)
		var label="折箭 × "+str(returned) if returned>0 else "弹反 × "+str(count)
		fx("note",origin if beam_end==null else origin.lerp(beam_end,0.55),GOLD,0.64,0,Vector2.ZERO,0,0,label)
		play_fx("parry")

func slash(p,dir,r,arc,amount,element,plus,backhand=false,inscribe=false,twin=false):
	fx("blade",p,HUES[FOX],SWING_TIME,r,Vector2.ZERO,dir.angle(),arc)
	effects.back().stroke=0 if arc==TAU else (2 if backhand else 1)
	if twin:
		fx("blade",p,HUES[FOX],SWING_TIME,r,Vector2.ZERO,(-dir).angle(),arc)
		effects.back().stroke=1 if backhand else 2
	var flashes=0
	for e in enemies:
		var d = e.p.distance_to(p)
		if d>=r+e.r: continue
		var facing=p.direction_to(e.p).dot(dir)
		if arc==TAU or d<1 or (d<24 and arc>=PI/2) or (absf(facing) if twin else facing)>cos(arc/2):
			# Record the actual contact before the slash can kill or displace it.
			if inscribe and e.hp>0: fox_links.contact(self,e)
			var edge=d>r*BLADE_EDGE
			if weapon_swing and edge and e.hp>0 and blade_tip==null: blade_tip=e
			if flashes<6 and e.hp>0:
				fx("cut",p+(e.p-p).limit_length(r),GOLD if edge else WHITE,0.12,13 if edge else 8,Vector2.ZERO,(e.p-p).angle())
				flashes+=1
			var bonus=night.paths.blade_bonus(self,e) if weapon_swing and not free_build.ranks.is_empty() else 0
			hit(e,amount*(1.35 if edge else 1.0)+bonus,FOX,element,plus,p)
			if weapon_swing and e.hp>0 and e.get("species","")=="bat" and (e.windup>0 or e.charge>0):
				interrupt_attack(e,GOLD)
				play_fx("parry")
			if e.k!=BOSS and e.windup<=0 and e.charge<=0:
				e.push=p.direction_to(e.p)*(31 if arc==TAU else 15)

func staff_hit(e,amount,element,plus,feed,origin):
	if feed!=null and feed.left>0 and e.hp>0 and not is_same(e,feed.source):
		if feed.element==FIRE and e.burn<=0:
			feed.left-=1
			ignite(e,0,STAG)
		elif feed.element==ICE and e.ice<=0 and e.immune<=0:
			feed.left-=1
			chill(e,relay.frost,STAG)
	if weapon_swing and free_build.active and e.hp>0: stag_links.contact(e)
	hit(e,amount,STAG,element,plus,origin)

func chain(p,first,amount,count,element,plus,feed=null):
	var used = []
	var from = p
	var e = first
	for i in count:
		if e==null: break
		if i>0: combo_hits[STAG]+=1
		fx("bolt",from,HUES[3],0.17,1,e.p)
		staff_hit(e,amount,element,plus,feed,from)
		used.append(e)
		from = e.p
		e = nearest(from,166,used)
		amount *= 0.81

func is_relay(z):
	return z.k=="post" or (z.k=="bait" and z.mask==STAG)

func grass_conduit(point) -> int:
	if grass_wire.active:
		for i in glade.patches.size():
			if point.distance_squared_to(glade.patches[i])<=glade.rules.radius**2: return i
	return -1

func manual_arc(p,dir,reach=ARC_REACH):
	# Preview and attack use the same source. Aiming at an empty plant
	# is intentional, so the hunter can lay a trap between packs.
	var patch=grass_conduit(cursor)
	if patch>=0:
		var plant=glade.patches[patch]
		return [plant,nearest(plant,reach)]
	var post=null
	var best=50.0
	for z in zones:
		if not is_relay(z): continue
		var d=z.p.distance_to(cursor)
		if d<best and nearest(z.p,reach)!=null:
			best=d
			post=z
	if cave.charge_left>0 and cursor.distance_to(cave.pillar)<best:
		var via=nearest(cave.pillar,reach)
		if via!=null: return [cave.pillar,via]
	if post!=null: return [post.p,nearest(post.p,reach)]
	var target=null
	best=0.74
	var end=p+dir*reach
	var focus=Geometry2D.get_closest_point_to_segment(cursor,p,end)
	for e in enemies:
		if e.hp<=0 or p.distance_to(e.p)>=reach: continue
		var score=p.direction_to(e.p).dot(dir)-e.p.distance_to(focus)*0.0004
		if score>best:
			target=e
			best=score
	return [p,target]

func auto_relay(p,target):
	var source=p
	# A resonating cave pillar can conduct staff attacks. It has no dash
	# charge of its own and does not take up one of the three post slots.
	if grass_wire.active and grass_wire.left>0:
		for plant in glade.patches:
			if plant.distance_squared_to(target.p)<source.distance_squared_to(target.p):
				source=plant
	if cave.charge_left>0 and cave.pillar.distance_squared_to(target.p)<p.distance_squared_to(target.p):
		source=cave.pillar
	for z in zones:
		if is_relay(z) and z.p.distance_squared_to(target.p)<source.distance_squared_to(target.p):
			source=z.p
	return source

func sample_relay(p,post):
	if p.is_equal_approx(post): return null
	var sample=relay_sample
	sample.source=null
	sample.element=-1
	sample.left=int(relay.limit)
	var wall=fire_crossing(p,post)
	var best=INF
	if wall!=null:
		best=p.distance_squared_to(wall)
		sample.point=wall
		sample.element=FIRE
	for e in enemies:
		if e.hp<=0 or (e.burn<=0 and e.ice<=0 and e.frost<=0): continue
		var contact=Geometry2D.get_closest_point_to_segment(e.p,p,post)
		var distance=p.distance_squared_to(contact)
		if distance>=best or e.p.distance_to(contact)>relay.width+e.r: continue
		best=distance
		sample.source=e
		sample.point=contact
		sample.element=ICE if e.ice>0 or e.frost>0 else FIRE
	return sample if sample.element>=0 else null

func relay_feedback(feed,post):
	if feed.left>=relay.limit: return
	var cold=feed.element==ICE
	var hue=HUES[CROW] if cold else FLAME
	fx("ring",feed.point,hue,0.23,34)
	fx("bolt",feed.point,hue,0.22,1,post)
	if elapsed>=relay_notice_at:
		relay_notice_at=elapsed+relay.notice_interval
		var text="引雷传霜" if cold else "引雷传火"
		fx("reaction",post,hue,0.7,0,Vector2.ZERO,0,0,text+" × %d"%(int(relay.limit)-feed.left))
		play_fx("split")

func ground_shot(p,post):
	# One enemy shot per live staff cast. The post's own pulses never intercept.
	if p.is_equal_approx(post): return
	var closest=null
	for b in shots:
		if b.mask!=-1: continue
		var point=Geometry2D.get_closest_point_to_segment(b.p,p,post)
		if b.p.distance_squared_to(point)>relay.width*relay.width: continue
		if closest==null or p.distance_squared_to(b.p)<p.distance_squared_to(closest.p): closest=b
	if closest==null: return
	closest.t=0
	shots.erase(closest)
	if closest.get("gold_tail",false): reward_banner("雷柱截弹")
	fx("ring",closest.p,MINT,0.18,26)
	fx("note",closest.p+p.direction_to(post)*48,MINT,0.55,0,Vector2.ZERO,0,0,"截弹")
	burst(closest.p,MINT,5)

func forge_mask():
	if wave not in [1,3] or starting_pair.size()!=2: return -1
	return current()

func forge_choices():
	return masteries if wave==3 else forms

func mastery_ready():
	return masteries[current()]>0 and strikes[current()]>=int(MaskPass.rules.mastery_interval)-1

func imprint_form(mask):
	if growth.WIDE in growth.owned[mask]: return growth.WIDE
	if growth.FOCUSED in growth.owned[mask]: return growth.FOCUSED
	return -1

func weapon(mask):
	if not free_build.ranks.is_empty():
		return night.weapon(self,mask)
	var base=Armory.profiles[mask][forms[mask]]
	return growth.profile(self,mask,base) if free_build.active else base

func build_swing(mask,mult,origin,dir,w):
	if not free_build.active or mult!=1.0 or mask!=current(): return
	if hunt.route==1: hunt.swing.clear()
	if spiders.active: spiders.swing.clear()
	if free_build.ranks.is_empty(): partner_attack.swing(self,mask,pair[1-hand],origin,dir,w)
	growth.swing(self,mask,origin,dir,w)

func opener_name(mask,card):
	if card<0: return ""
	var style=Book.style(card)
	if not Armory.matches(mask,forms[mask],style): return ""
	return Armory.openers[mask][style].title

func next_weapon():
	var m=current()
	if not free_build.ranks.is_empty(): return night.paths.profile(self,m,weapon(m))
	if mastery_ready(): return Armory.boosted(m,masteries[m])
	if opener_pending[m]:
		return Armory.boosted(m,forms[m])
	return weapon(m)

# Only contacts from one projectile or one sword pass may share a tether.
# Beam hits include a preferred target, so use depth along its real axis.
func sever_puppet(seen,mask,axis=null):
	if puppet.phase!="bind": return
	for prior in seen:
		if not prior.has("paper_guard"): continue
		if axis!=null and (puppet.foe.p-prior.p).dot(axis)<=0: continue
		puppet.pierce(self,mask)
		return

func thunder_beam(origin,target,w,mult,element,plus,feed=null):
	var path=Armory.beam_path(enemies,origin,target,w.get("reach",ARC_REACH),w)
	fx("beam",origin,HUES[STAG],0.19,w.width,path.end)
	for e in path.hits:
		if e.has("puppeteer") and mult==1.0:
			sever_puppet(path.hits,STAG,path.end-origin)
		burst(e.p,HUES[STAG],3)
		staff_hit(e,w.damage*mult,element,plus,feed,origin)

func blade_arc(w,index):
	if free_build.ranks.is_empty() and index%3==2 and not w.has("title") and not w.get("focused",false): return TAU
	return minf(TAU,w.arc*free_build.projectile_size())

func drum_aim():
	return manual and drum_beat.preview(self)

func bamboo_aim():
	return BambooStrike.preview(self) if manual and bamboo.phase=="rustle" else 0

func open_gate():
	if kiln.active and not kiln.safe: return kiln
	if bell_forge.active and not bell_forge.safe and bell_lanes.warning: return bell_forge
	return null

func kiln_aim():
	if not manual: return -1
	var gate=open_gate()
	return gate.contact(self,current(),hero,aim,next_weapon(),combo) if gate!=null else -1

func briar_contact(mask,p,dir,w,index):
	var reach=w.get("reach",ARC_REACH)
	if mask==FOX:
		# A wide swing can cut a vine beside the aim axis. Prefer the
		# cursor when it lies in the sector, then try the closest root.
		var arc=blade_arc(w,index)
		for at in [cursor,p]:
			var q=Geometry2D.get_closest_point_to_segment(at,hunt.ends[0],hunt.ends[1])
			var d=q.distance_to(p)
			if d<=reach+Hunt.WIDTH and (arc==TAU or d<Hunt.WIDTH or p.direction_to(q).dot(dir)>=cos(arc/2)):
				return q
	return hunt.crossing(p,p+dir*reach,0 if mask in [FOX,STAG] else SHOT_RADIUS)

func briar_aim():
	if not manual or not hunt.can_cut() or hunt.briar.opened: return null
	var at=briar_contact(current(),hero,aim,next_weapon(),combo)
	return hunt.briar.preview(hunt,at,current()) if at!=null else null

func attack(mask,p,dir,index,mult,element,plus,controlled,profile=null):
	var w=weapon(mask) if profile==null else profile
	var burst_haste=1.0
	if profile==null and mult==1.0 and mask==current() and not free_build.ranks.is_empty():
		w=night.paths.profile(self,mask,w)
	var target = auto_target(p,mask) if not controlled and mult==1.0 else nearest(p)
	if target==null and not controlled: return 0.05
	if roller.phase=="stun" and controlled and mult==1.0 and mask==current(): bank.launch(self,false)
	if controlled and mult==1.0 and current()==mask and mask in [FOX,STAG]:
		if plumes.active: pluck.melee(self,mask,p,dir,w,index)
		if rope_span.active: rigging.melee(self,mask,p,dir,w,index)
		if saw.active: saw_counter.melee(self,mask,p,dir,w,index)
		if powder.active: kegs.melee(self,mask,p,dir,w,index)
		if bell_kind==POWDER: kick.melee(self,mask,p,dir,w,index)
		if resin.active: sap.melee(self,mask,p,dir,w,index)
		if mist.active: bloom.melee(self,mask,p,dir,w,index)
		if dock.active: chimes.melee(self,mask,p,dir,w,index)
		if gale.active: drift.melee(self,mask,p,dir,w,index)
		if river.active or bell_kind==RIVER: lantern.melee(self,mask,p,dir,w,index)
		if shoal.active: ripple.melee(self,mask,p,dir,w,index)
		if well.phase=="open": sling.melee(self,mask,p,dir,w,index)
		if bell_well.phase=="open": return_stars.melee(self,mask,p,dir,w,index)
		var gate=open_gate()
		if gate!=null:
			var at=gate.contact(self,mask,p,dir,w,index)
			if at>=0:
				var point=gate.targets[at]
				if gate.hit(self,point,point,0,pair[1-hand]) and mask==STAG:
					fx("bolt",p,HUES[STAG],0.19,1,point)
	if bamboo.phase=="rustle" and controlled and mult==1.0 and current()==mask and mask in [FOX,STAG]:
		BambooStrike.melee(self,mask,p,dir,w,index)
	if hunt.route==2 and controlled and mask in [FOX,STAG] and free_build.active and mult==1.0 and current()==mask and hunt.can_cut() and not hunt.briar.opened:
		var at=briar_contact(mask,p,dir,w,index)
		if at!=null and hunt.briar.open(self,at,mask,pair[1-hand]) and mask==STAG:
			fx("bolt",p,HUES[STAG],0.19,1,at)
	if mask==FOX:
		if not controlled and p.distance_to(target.p)>w.reach-2+target.r: return 0.04
		if not free_build.ranks.is_empty() and current()==mask and mult==1.0: night.paths.begin_blade()
		var paired=free_build.active and current()==FOX and mult==1.0 and fox_links.form_for(self)>=0
		# Resolve the previous blade before this swing. Echoes, E and aid never enter here.
		var returning=paired and fox_links.start(self,p,dir,w.reach)
		build_swing(mask,mult,p,dir,w)
		if w.get("parry",false): deflect(p,1.0,{"radius":w.reach},dir)
		borrowed.armed=mult==1.0 and current()==mask
		if honey.active and controlled and mult==1.0 and current()==mask: honey_sting.swing=honey_sting.launch(self)
		aimed_swing=controlled
		weapon_swing=borrowed.armed
		var arc=blade_arc(w,index)
		if weapon_swing and controlled and reversal.valid():
			reversal.slash(self,p,dir,w.reach,arc,mask)
		if weapon_swing and glade.active and free_build.active:
			grass.slash(self,p,dir,w.reach,arc,pair[1-hand])
		slash(p,dir,w.reach,arc,w.damage*mult,element,plus,index%3==1,paired and not returning,w.get("shape",0)==12)
		if weapon_swing and w.get("shape",0)==13: night.forms.after_cut(self,p,dir,w.reach,arc,w.damage)
		aimed_swing=false
		honey_sting.swing=0
		weapon_swing=false
		borrowed.armed=false
		weapon_landed(mask,weapon_contact,p,dir,w.reach)
		if paired: fox_links.finish(self)
		weapon_contact=null
		blade_tip=null
	elif mask==STAG:
		var from = p
		if controlled:
			if mult==1.0 and current()==mask and reversal.valid():
				var knot=reversal.p
				if reversal.cut(self,p,p+dir*w.get("reach",ARC_REACH),0,mask,"引雷"):
					fx("bolt",p,HUES[STAG],0.16,1,knot)
			var route=manual_arc(p,dir,w.get("reach",ARC_REACH))
			from=route[0]
			target=route[1]
			if grass_wire.active and mult==1.0 and current()==STAG:
				var patch=grass_conduit(cursor)
				if patch>=0: grass_wire.charge(self,patch)
		else:
			from=auto_relay(p,target)
		if target!=null and from.distance_to(target.p)<w.get("reach",ARC_REACH):
			build_swing(mask,mult,from,dir,w)
			borrowed.armed=mult==1.0 and current()==mask
			if honey.active and controlled and mult==1.0 and current()==mask: honey_sting.swing=honey_sting.launch(self)
			aimed_swing=controlled
			weapon_swing=borrowed.armed
			var feed=null
			if from!=p:
				fx("bolt",p,HUES[STAG],0.17,1,from)
				if mult==1.0:
					ground_shot(p,from)
					feed=sample_relay(p,from)
			var paired=weapon_swing and free_build.active and stag_links.form_for(self)>=0
			if paired: stag_links.start(self,from,from!=p)
			if not free_build.ranks.is_empty():
				night.thunder.strike(self,from,target,w,mult,element,plus,feed)
			elif w.get("radial",false):
				var struck=[]
				if paired: fx("ring",from,HUES[STAG],0.17,40)
				else: fx("pulse",from,HUES[STAG],0.27,ARC_REACH)
				for i in int(w.count):
					var victim=target if i==0 else nearest(from,ARC_REACH,struck)
					if victim==null: break
					struck.append(victim)
					fx("bolt",from,HUES[STAG],0.25,1,victim.p)
					staff_hit(victim,w.damage*mult,element,plus,feed,from)
			elif w.beam: thunder_beam(from,target,w,mult,element,plus,feed)
			else: chain(from,target,w.damage*mult,int(w.count),element,plus,feed)
			aimed_swing=false
			honey_sting.swing=0
			weapon_swing=false
			borrowed.armed=false
			if feed!=null: relay_feedback(feed,from)
			weapon_landed(mask,weapon_contact,p,dir)
			weapon_contact=null
			if paired and stag_links.finish(self):
				var rules=stag_links.rules.feedback
				if elapsed>=stag_notice_at:
					stag_notice_at=elapsed+rules.interval
					var sub=stag_links.last_sub
					var caption=stag_links.rule(sub,stag_links.last_form).name
					if stag_links.last_relay: caption="借力 · "+caption
					fx("stag_link",stag_links.last_end,HUES[sub],rules.life,sub,stag_links.last_points[0],stag_links.last_form,0,caption)
		elif controlled and not w.has("title"):
			var tip=from if grass_conduit(cursor)>=0 else p+dir*365
			if p!=tip: fx("bolt",p,HUES[STAG],0.13,1,tip)
		else: return 0.06
	else:
		if (mask==WOLF or not free_build.ranks.is_empty()) and not controlled and p.distance_to(target.p)>w.reach+target.r:
			return 0.04
		build_swing(mask,mult,p,dir,w)
		# Share only this volley's contacts and one opportunity to split.
		var volley={"hits":[],"spent":false,"swap":swaps if mult==1.0 and current()==mask else -1,
			"origin":p,"hand":hand_revision}
		if mask==CROW and not free_build.ranks.is_empty():
			var arrow_form=growth.shape_id(CROW)
			if arrow_form>=0: volley.arrow_form=arrow_form
		if (reversal.active or lake.active) and controlled and mult==1.0 and current()==mask: volley.aimed=true
		# The whole volley owns its shape and partner, even if Q is pressed in flight.
		if free_build.active and mask in [CROW,WOLF] and current()==mask and mult==1.0:
			if hunt.route==1: volley.ward_partner=pair[1-hand]
			var gate=open_gate() if controlled else null
			if gate!=null:
				volley.forge_event=gate.serial
				volley.forge_partner=pair[1-hand]
			if controlled and alley.active and alley.phase=="stun":
				volley.breach=alley.index
				volley.breach_partner=pair[1-hand]
			if controlled and resin.active and resin.phase in ["warn","pour","settle"]:
				volley.resin_event=resin.index
				volley.resin_partner=pair[1-hand]
			if controlled and mist.phase in ["grow","lock"]:
				volley.mist_event=mist.index
				volley.mist_partner=pair[1-hand]
			if controlled and dock.active and chimes.ready(self):
				volley.dock_index=dock.index
				volley.dock_partner=pair[1-hand]
			if controlled and market.phase in ["warn","run"]: volley.market_event=market.index
			if controlled and plumes.phase=="warn": pluck.tag(self,volley,mask,p,dir,w,index)
			if controlled and eclipse.active and eclipse_reply.ready(self): volley.eclipse_event=eclipse.index
			if controlled and rope_span.active and rigging.aim_knot(self): volley.span_index=rope_span.index
			if controlled and saw.phase in ["out","stick"]: volley.saw_index=saw.index
			if controlled and powder.phase=="burn": volley.powder_index=powder.index
			if controlled and kick.ready(self): volley.kick_event=bell_index
			if controlled and marsh.phase=="charge": volley.marsh_index=marsh.index
			if controlled and gale.active and gale.phase in ["warn","blow"]:
				volley.gale_index=gale.index
				volley.gale_partner=pair[1-hand]
			if controlled and (river.active or bell_kind==RIVER) and lantern.stock>0:
				volley.river_index=lantern.scene(self).index
				volley.river_batch=lantern.releases
			if controlled and shoal.phase in ["stalk","lock"]:
				volley.shoal_index=shoal.index
				volley.fish_partner=pair[1-hand]
			if controlled and well.phase in ["pull","open"]: volley.well_index=well.index
			if controlled and bell_well.phase in ["rain","open"]:
				volley.echo_well=bell_well.index
				volley.echo_form=imprint_form(mask)
			if controlled and honey.active and honey.marked():
				volley.pollen=honey_sting.launch(self)
				volley.bee_partner=pair[1-hand]
			if controlled and drum.phase in ["raise","lock"] and drum.owner<0:
				volley.drum_event=drum.index
				volley.drum_partner=pair[1-hand]
			if controlled and bamboo.phase=="rustle":
				volley.bamboo_partner=pair[1-hand]
				volley.grove=bamboo.index
			# Only deliberate shots can turn a lamp. Keep the partner and
			# wolf upgrade from the shot, even if the player swaps mid-flight.
			if controlled and hunt.route==2: volley.briar_partner=pair[1-hand]
			if controlled and ferry.active and WOLF in pair:
				volley.ferry_aim=true
				volley.wolf_form=wolf_links.form_for(self)
			var links=crow_links if mask==CROW else wolf_links
			var form=links.form_for(self)
			if form>=0:
				volley.form=form
				volley.sub=pair[1-hand]
				volley.linked=false
				if mask==WOLF:
					volley.axis=dir.normalized()
					volley.sites=[]
		if not free_build.ranks.is_empty() and mult==1.0 and current()==mask:
			volley.charge=traits.release(self,mask)
			burst_haste=night.paths.launch(self,mask,volley,w)
			if mask==WOLF: night.reactions.launch(self,volley)
		var speed=w.speed*free_build.projectile_speed()
		volley.scale=free_build.projectile_size()
		var half=int(w.count/2)
		# When several arrows overlap at point-blank range, spend the central arrow first.
		var lanes=range(-half,half+1)
		if mask==CROW and half>0:
			lanes.erase(0)
			lanes.push_front(0)
		for i in lanes:
			shots.append({"p":p,"v":dir.rotated(i*w.spread)*speed,"mask":mask,"weapon":w,
				"t":w.reach/speed,"seen":[],"volley":volley,"lane":i,"heated":false,"mult":mult,"element":element,"plus":plus})
	if w.has("title"):
		fx("note",p,GOLD,0.82,0,Vector2.ZERO,0,0,w.title)
		fx("ring",p,GOLD,0.22,54)
		play_fx("split")
	if imprint.phase=="record" and mult==1.0 and current()==mask:
		imprint.record(self,mask,p,dir,imprint_form(mask),controlled)
	if mult==1.0:
		attack_fired=true
		play_fx(["arrow","slash","gun","zap"][mask])
	if mask in [FOX,STAG]: burst_haste*=free_build.instant_haste()
	return w.interval / burst_haste / (free_build.haste() if free_build.active else 1.0+wave*hunter.wave_haste)

func bound(p):
	return p.clamp(FIELD.position,FIELD.end)

func pincer(z):
	# Keep the original pair and starting point even after a free cast or awakened follow.
	z.armed=false
	# Capture the escape lane before either finisher can kill the thief.
	if thief.foe!=null: thief.pincer(self,z.anchor,hero)
	if powder.active: kegs.pincer(self,z)
	var dir=z.anchor.direction_to(hero)
	var middle=(hero+z.anchor)*0.5
	# Resolve frost before the blade so either order can shatter the same group.
	var first_old=z.partner!=CROW
	for old in [first_old,not first_old]:
		var origin=z.anchor if old else hero
		var target=hero if old else z.anchor
		var mask=z.mask if old else z.partner
		entry(mask,origin,dir if old else -dir,target,shade_rules.pincer_share,SHADE)
		fx("ring",origin,HUES[mask],0.28,47)
	if relic.active: relic.shade(self,z.anchor,hero,z.mask)
	fx("sever",z.anchor,GOLD,0.26,18,hero)
	fx("note",middle,GOLD,0.85,0,Vector2.ZERO,0,0,"留身夹击")
	play_fx("weave")

func update_zones(dt):
	for a in delayed.duplicate():
		if elapsed>=a[0]:
			entry(a[1],a[2],a[3],a[4],0.6,a[5])
			# A throw replays from its landing site, a staff from its post.
			# Use the stored cast, even if the hunter switched masks.
			if relic.active: relic.echo(self,a[4] if a[1]==STAG else a[2],a[1])
			if free_build.active:
				fx("note",a[2],Book.COLORS[ECHO],0.65,0,Vector2.ZERO,0,0,"回响 · "+("雷电塔" if a[1]==STAG and not free_build.ranks.is_empty() else Book.technique(a[1],a[5]).name))
			delayed.erase(a)
	for z in zones.duplicate():
		z.t-=dt
		if z.t<=0:
			# A wolf husk left intact burns down into a wall. Awakened bait already has its aftercast.
			if z.k=="bait" and z.mask==WOLF and not z.plus:
				entry(WOLF,z.p,z.axis,z.p,0.0,BAIT)
			zones.erase(z)
			continue
		z.cd-=dt
		if z.follow: z.p=hero-Vector2(32,20)
		if resin.active and z.get("sap_event",-1)==resin.index: sap.field(self,z)
		if mist.active and z.has("mist_partner"): bloom.field(self,z)
		if z.k=="shade" and z.armed and z.anchor.distance_to(hero)>=shade_rules.radius:
			pincer(z)
		if z.cd>0: continue
		var element = z.element if elapsed<z.until else -1
		bonus_turn=z.get("link_turn",-1)
		match z.k:
			"recall":
				zones.erase(z)
				resolve_recall(z)
			"blast":
				zones.erase(z)
				var blast=Book.links.blast
				fx("ring",z.p,HUES[WOLF],0.3,blast.radius)
				burst(z.p,HUES[WOLF],14)
				play_fx("ember")
				for e in enemies:
					if e.hp>0 and z.p.distance_to(e.p)<blast.radius:
						record_link(bonus_turn)
						damage(e,blast.damage*power,false,z.mask)
			"afterbolt":
				zones.erase(z)
				night.thunder.echo(self,z)
			"post":
				if z.has("night_tower"):
					night.thunder.fire(self,z)
					bonus_turn=-1
					continue
				var move=z.get("technique",Book.technique(STAG,ECHO))
				var t = nearest(z.p,move.radius)
				if t!=null:
					if z.get("pulse",false):
						fx("pulse",z.p,HUES[STAG],0.28,move.radius)
						var used=[]
						for i in int(move.targets):
							if t==null: break
							used.append(t)
							fx("bolt",z.p,HUES[STAG],0.18,1,t.p)
							hit(t,move.damage*z.mult,STAG,element,z.plus,z.p)
							t=nearest(z.p,move.radius,used)
					else: chain(z.p,t,move.damage*z.mult,int(move.targets),element,z.plus)
					z.cd=0.95
			"wind":
				z.cd=0.26
				pull(z.p,z.p,WIND_REACH,z.mask)
			"wall":
				z.cd=0.12
				for e in enemies:
					if Geometry2D.get_closest_point_to_segment(e.p,z.p-z.axis,z.p+z.axis).distance_to(e.p)<e.r+crossing.wall_half_width:
						ignite(e)
						if not e in z.seen:
							z.seen.append(e)
							hit(e,z.technique.damage*z.mult,WOLF,element,z.plus,z.p)
			"shade":
				var t = nearest(z.p)
				if t!=null:
					var control = z.follow and manual
					var direction=aim if control else z.p.direction_to(t.p)
					if direction!=Vector2.ZERO: z.facing=direction
					z.cd=attack(z.mask,z.p,z.facing,z.combo,shade_rules.attack_share,-1,false,control)
					if z.cd>0.1:
						z.combo+=1
						z.attack_at=elapsed
		bonus_turn=-1

func hurt(source,towards=Vector2.ZERO):
	if invul>0: return
	hit_dir=towards.normalized()
	hit_left=0.72
	hp-=1
	last_hit=source
	impact_time=0.055
	invul=hunter.hurt_invulnerability
	flash=0.22
	shaken=0.18
	fx("note",hero,RED,0.54,0,Vector2.ZERO,0,0,"−1")
	burst(hero,RED,14)
	play_fx("hurt")

func projectile(p,v):
	shots.append({"mask":-1,"p":p,"v":v,"t":6.0})

func ember_target(source):
	return Ember.preview(self,source)

func arrow_cut_target(source):
	if source.has("cut_link"): return null
	return Ember.link_preview(self,source)

# Shared by actual projectile travel and the aiming guide. Parallel fire lanes count.
func fire_crossing(start,finish,include_trail=true,lamp_only=false,ordered=false):
	var first=elements_tool.fire_crossing(start,finish) if include_trail else null
	if resin.active and not lamp_only and sap.partner==WOLF:
		var point=sap.flame(self,start,finish)
		if point!=null and (first==null or start.distance_squared_to(point)<start.distance_squared_to(first)): first=point
	var best=INF if first==null else start.distance_squared_to(first)
	for z in zones:
		if z.k!="wall" or z.t<=0: continue
		if lamp_only and not z.get("lamp_wall",false): continue
		# A victim can be inside the near half of the wall. Compare the
		# first contact with its edge, not the point closest to its axis.
		if ordered:
			var at=WallContact.capsule(start,finish,z.p,z.axis,crossing.wall_half_width)
			if at>=0:
				var entry=start.lerp(finish,at)
				var depth=start.distance_squared_to(entry)
				if depth<best:
					best=depth
					first=entry
			continue
		var a=z.p-z.axis
		var b=z.p+z.axis
		if Geometry2D.get_closest_point_to_segment(start,a,b).distance_to(start)<=crossing.wall_half_width:
			return start
		if start==finish: continue
		var pair_points=Geometry2D.get_closest_points_between_segments(start,finish,a,b)
		if pair_points[0].distance_to(pair_points[1])>crossing.wall_half_width: continue
		var d=start.distance_squared_to(pair_points[0])
		if d<best:
			best=d
			first=pair_points[0]
	return first

func split_volley(b,victim):
	if b.volley.spent: return
	b.volley.spent=true
	var excluded=[victim]
	var ice=b.mask==CROW
	var col=HUES[b.mask]
	for i in int(crossing.max_targets):
		var other=nearest(victim.p,crossing.split_range,excluded)
		if other==null: break
		excluded.append(other)
		fx("fork",victim.p,col,0.24,0,other.p,1 if i==0 else -1)
		burst(other.p,col,4)
		if ice: chill(other,1,CROW)
		else: ignite(other,0,WOLF)
		# Indirect, no extra projectile, mark charge, pellet count or second fork.
		damage(other,b.weapon.damage*b.mult*power*crossing.damage_share,false,b.mask)
	if excluded.size()>1:
		impact_time=maxf(impact_time,0.024)
		play_fx("split")
	if elapsed>=crossing_notice_at:
		crossing_notice_at=elapsed+crossing.notice_interval
		var note="借火 · 点燃"
		if excluded.size()>1: note=("火箭 · 分叉减速" if not free_build.ranks.is_empty() else "火箭 · 分叉叠霜") if ice else "跳弹 · 传火"
		fx("note",victim.p,GOLD,0.66,0,Vector2.ZERO,0,0,note)

func show_crow_link(volley,point):
	var color=HUES[volley.sub]
	var label=""
	if elapsed>=crow_notice_at:
		crow_notice_at=elapsed+crow_links.rules.feedback.interval
		label=crow_links.rule(volley.sub,volley.form).name
	fx("crow_link",point,color,crow_links.rules.feedback.life,volley.sub,volley.link_a,volley.form,0,label)

func update_shots(dt):
	if uses_night_arrows(): night.fox_return.tick(self,dt)
	var bait=live_decoy() if not shots.is_empty() else null
	if night.active and not zones.is_empty() and not shots.is_empty():
		night.fire_guard.resolve(self,dt,bait)
	for b in shots.duplicate():
		# A borrowed fox blade can parry a later bullet during this same pass.
		if b.t<=0: continue
		if b.has("reaver"):
			night.creatures.reaver.travel(self,b,dt,bait)
			if b.t<=0: shots.erase(b)
			continue
		var old=b.p
		if gale.active and gale.phase in ["blow","reverse"]:
			if drift.advance(self,b,minf(b.t,dt)): continue
		else: b.p+=b.v*minf(b.t,dt)
		b.t-=dt
		if b.mask==-1:
			if b.has("ember_owner") and Ember.contact(self,b,old,bait):
				b.t=0
			elif resin.active and sap.parry(self,old,b.p):
				b.t=0
			elif alley.active and rubble.block(self,old,b):
				if bell_kind==ALLEY: wall_echo.catch_shot(self,b)
				b.t=0
			elif intercept_decoy(bait,old,b.p):
				if b.get("gold_tail",false): reward_banner("假身夺弹")
				b.t=0
			elif hunt.route==1 and hunt.lantern.count>0 and hunt.lantern.block(self,b,old,b.p):
				b.t=0
			elif b.has("heavy_coil"):
				coil_round.travel(self,b,old)
			elif bell_kind==RIVER and bell_river.block(self,b,old,dt):
				b.t=0
			elif bell_kind==WELL and bell_well.block(self,b,old):
				b.t=0
			elif bell_kind==QUARRY and bell_quarry.block(self,b,old):
				b.t=0
			elif quarry.active and quarry.block(self,b,old):
				b.t=0
			elif relic.active and relic.intercept(self,b,old):
				b.t=0
			elif b.has("lamp_spark") and b.p.distance_squared_to(b.lamp_origin)<lamp.rules.arm_distance**2:
				pass
			elif b.p.distance_to(hero)<SHOT_HIT_RADIUS:
				var source="月弩齐射" if b.get("outpost_arrow",false) else "敌方弹幕"
				if b.has("night_source"): source=b.night_source
				if b.has("maw_spit"): source=maw.rules.source
				if b.has("mist_spore"): source=mist.rules.source
				if b.has("kite"): source=mill.rules.source
				if b.has("gale_event"): source=bell_gale.rules.source if b.get("bell_gale",false) else gale.rules.source
				if b.has("river_event"): source=bell_river.rules.source
				if b.has("alley_event"): source="守钟者 · 断垣齐射"
				if b.has("well_event"): source="守钟者 · 飞星"
				if b.has("tomb_event"): source=bell_tomb.rules.source
				if b.has("saw_event"): source="守钟者 · 旋刃齐射"
				hurt(lamp.rules.source if b.has("lamp_spark") else source,-b.v)
				b.t=0
		else:
			if plumes.phase=="warn" and b.volley.get("plume_index",-1)==plumes.index:
				pluck.projectile(self,b,old)
			if rope_span.phase=="warn" and b.volley.get("span_index",-1)==rope_span.index:
				rigging.projectile(self,b,old)
			if saw.active and b.volley.get("saw_index",-1)==saw.index:
				saw_counter.projectile(self,b,old)
			if powder.active and b.volley.get("powder_index",-1)==powder.index:
				kegs.projectile(self,b,old)
			if bell_kind==POWDER and b.volley.get("kick_event",-1)==bell_index:
				kick.projectile(self,b,old)
			if resin.active and b.volley.get("resin_event",-1)==resin.index:
				sap.projectile(self,b,old)
			var plants=glade.active and free_build.active and b.mult==1.0
			var ordered=plants and night.active and b.mask in [CROW,WOLF] and not free_build.ranks.is_empty()
			var wall=null
			if not b.heated and (not zones.is_empty() or elements_tool.trail_count>0 or (resin.active and sap.partner==WOLF)):
				wall=fire_crossing(old,b.p,true,false,ordered)
				if wall!=null and not ordered:
					b.heated=true
					fx("ring",wall,GOLD,0.16,16)
			if plants and not ordered: grass.bolt(self,b.mask,old,b.p)
			var lifted=null
			if dock.active and b.volley.get("dock_index",-1)==dock.index:
				chimes.projectile(self,b,old)
			if mist.active and b.volley.get("mist_event",-1)==mist.index:
				bloom.projectile(self,b,old)
			if (river.active or bell_kind==RIVER) and b.volley.get("river_index",-1)==lantern.scene(self).index:
				lantern.projectile(self,b,old)
			if shoal.active and b.volley.get("shoal_index",-1)==shoal.index:
				lifted=ripple.projectile(self,b,old)
			if bell_well.phase=="open" and b.volley.get("echo_well",-1)==bell_well.index:
				return_stars.projectile(self,b,old)
			if well.phase=="open" and b.volley.get("well_index",-1)==well.index:
				sling.projectile(self,b,old)
			if b.volley.has("forge_event"):
				var gate=open_gate()
				if gate!=null and gate.serial==b.volley.forge_event:
					gate.hit(self,old,b.p,SHOT_RADIUS,b.volley.forge_partner)
			if bamboo.phase=="rustle" and b.volley.get("grove",-1)==bamboo.index:
				BambooStrike.projectile(self,b,old)
			if ferry.active and b.volley.get("ferry_aim",false):
				ferry.brand(self,old,b.p,b.volley)
			if b.volley.has("briar_partner") and hunt.can_cut() and not hunt.briar.opened:
				var at=hunt.crossing(old,b.p,SHOT_RADIUS)
				if at!=null: hunt.briar.open(self,at,b.mask,b.volley.briar_partner)
			if reversal.valid() and b.volley.get("aimed",false):
				reversal.cut(self,old,b.p,0,b.mask,"冰箭" if b.mask==CROW else "火铳")
			var group=b.volley.hits
			var live=not free_build.ranks.is_empty()
			var shape=b.weapon.get("shape",0)
			var targets=night.forms.contacts(self,b,old,lifted) if live else enemies
			if ordered: night.forms.add_terrain(self,b,old,wall)
			for slot_index in targets.size():
				var e=targets[slot_index]
				if e is int:
					night.forms.touch_terrain(self,b,old,slot_index)
					continue
				if e.hp<=0 or e in b.seen: continue
				if not live and e.p.distance_squared_to(b.p)>(e.r+SHOT_RADIUS)**2 and not is_same(e,lifted): continue
				if b.mask==CROW and e in group and not b.get("returning",false): continue
				var hot=e.burn>0
				var carried=0
				if b.weapon.has("hit_cap") and group.count(e)>=b.weapon.hit_cap: continue
				if e.has("puppeteer") and b.mult==1.0: sever_puppet(b.seen,b.mask)
				b.seen.append(e)
				borrowed.armed=group.is_empty() and b.mask==current() and b.volley.get("swap",-1)==swaps
				group.append(e)
				if e.has("warded") and b.volley.has("ward_partner"):
					hunt.lantern.contact(self,e,b.mask,b.volley.ward_partner,b.volley)
				if honey.active and b.volley.has("pollen"):
					honey_sting.contact(self,e,b.volley.pollen,b.volley.bee_partner)
				if e.has("lamp_bandit") and b.volley.get("market_event",-1)==market.index:
					lamplight.strike(self,b.mask)
				if e.has("moonlit") and b.volley.get("eclipse_event",-1)==eclipse.index:
					eclipse_reply.strike(self,b.mask,b.volley.origin)
				if e.has("eel") and b.volley.get("marsh_index",-1)==marsh.index:
					marsh_surge.strike(self,b.mask,b.volley.origin)
				if e.has("drummer") and b.volley.get("drum_event",-1)==drum.index:
					drum.steal(self,b.volley.drum_partner)
				if alley.active and is_same(e,alley.foe) and b.volley.get("breach",-1)==alley.index:
					rubble.claim(self,b.volley.origin,b.mask,b.volley.breach_partner)
				if e.has("ice_beast") and b.volley.get("aimed",false): lake.contact(self,e,b.mask)
				if e.has("loom_spider") and b.mult==1.0: spiders.contact(self,e,b.mask,b.volley)
				var el = b.element
				var shot_damage=b.weapon.damage
				if not free_build.ranks.is_empty():
					shot_damage*=b.volley.get("charge",1.0)
					if b.mult==1.0: shot_damage*=night.paths.shot_bonus(self,b,e,b.volley.get("origin",old))
					if b.mask==CROW:
						shot_damage*=growth.arrow_multiplier(self,e)
					else:
						shot_damage=shot_damage*growth.pellet_multiplier(self,e)+growth.pellet_bonus(e,group.count(e))
						# Check before this pellet lights the target, once per entire volley.
						if group.size()==1 and b.volley.get("core",false) and hot:
							var core=growth.card(WOLF,night.paths.FINAL)
							shot_damage+=core.damage if b.weapon.get("tight",false) else core.base_damage
							fx("cut",e.p,GOLD,0.25,30,Vector2.ZERO,b.v.angle())
							play_fx("ember")
						ignite(e)
				if b.volley.has("arrow_form"): night.forms.arrow_hit(self,b,e.p)
				if live and b.mult==1.0 and (b.has("grass_ember") or b.weapon.get("pierce",1)+b.volley.get("pierce",0)>1):
					carried=night.reactions.transfer(self,b,e,hot)
				if b.heated: ignite(e,0,b.mask)
				if b.mask==CROW:
					chill(e,int(b.weapon.get("frost",1)),CROW,true,true)
					hit(e,(shot_damage+carried)*b.mult,CROW,el,b.plus,b.volley.get("origin",old),b.mult==1.0,hot)
					if b.mult==1.0: strike_fuse(e)
					if group.size()==1 and b.mult==1.0 and b.volley.get("hand",-1)==hand_revision:
						weapon_landed(b.mask,e,b.volley.origin,b.v.normalized(),0.0,b.volley)
					if b.volley.has("form") and not b.volley.linked:
						if crow_links.contact(self,b.volley,b.lane,e,b.v.normalized()):
							show_crow_link(b.volley,e.p)
					if b.heated: split_volley(b,e)
					# A reserve may have lit this enemy after direct impact.
					if live and not hot and e.burn>0 and carried==0 and b.mult==1.0 and b.weapon.pierce+b.volley.get("pierce",0)>1:
						night.reactions.transfer(self,b,e,true)
					if b.seen.size()>=b.weapon.pierce+b.volley.get("pierce",0):
						if shape==12 and not b.get("returning",false): b.coast=true
						else: b.t=0
						break
					if shape==13 and night.forms.bend(self,b,e): break
				else:
					var count = group.count(e)
					if free_build.ranks.is_empty() and (count==3 or b.weapon.get("ignite",false)): ignite(e)
					hit(e,(shot_damage+carried)*b.mult,WOLF,-1 if count>1 and el==ICE else el,b.plus,b.volley.get("origin",old),b.mult==1.0,hot)
					if b.volley.has("frost_turn"): night.reactions.shatter(self,b,e)
					if count==1 and b.mult==1.0: strike_fuse(e)
					if group.size()==1 and b.mult==1.0 and b.volley.get("hand",-1)==hand_revision:
						weapon_landed(b.mask,e,b.volley.origin,b.v.normalized(),0.0,b.volley)
					if b.heated: split_volley(b,e)
					# The third contact triggers once per volley, including a single piercing slug.
					if group.size()==3 and free_build.ranks.is_empty():
						combo_hits[WOLF]+=1
						fx("ring",e.p,HUES[2],0.18,b.weapon.shock)
						if b.mult>=1.0: impact_time=maxf(impact_time,0.024)
						for nearby in enemies:
							if e.p.distance_to(nearby.p)>=b.weapon.shock: continue
							if el==ICE: chill(nearby,1,WOLF)
							if nearby!=e: damage(nearby,13*power*b.mult,false,WOLF)
							if nearby.k!=BOSS and nearby.windup<=0 and nearby.charge<=0:
								nearby.push=b.v.normalized()*26
					if b.volley.has("form") and not b.volley.linked:
						if wolf_links.contact(self,b.volley,e,count) and elapsed>=wolf_notice_at:
							var feedback=wolf_links.rules.feedback
							wolf_notice_at=elapsed+feedback.interval
							var sub=b.volley.sub
							var name_tag=wolf_links.rule(sub,b.volley.form).name
							fx("wolf_link",e.p,HUES[sub],feedback.life,sub,e.p,b.volley.form,0,name_tag)
					if shape==12: night.forms.shell(self,e,b.mult)
					if b.seen.size()>=b.weapon.get("pierce",1):
						b.t=0
						break
			if shape==12 and b.mask==CROW and not b.get("returning",false) and (b.t<=0 or not FIELD.has_point(b.p)):
				night.forms.reverse_arrow(self,b)
		borrowed.armed=false
		if b.t<=0 or not Rect2(-50,-50,1380,820).has_point(b.p):
			shots.erase(b)

func reward_banner(reason):
	if banner_won: return
	banner_won=true
	free_card=card_cd<=0
	card_cd=0
	banner_notice=reason+("    /    接下来可连按两次 E" if free_card else "    /    技能已就绪，按 E 追击")
	banner_until=elapsed+1.6
	fx("ring",hero,GOLD,0.34,72)
	play_fx("ready")

func break_banner(captain):
	# Drop every special order before resolving any later damage or interruption.
	for ally in enemies:
		if not ally.has("salvo"): continue
		ally.erase("salvo")
		ally.erase("standard")
		ally.windup=0.0
		ally.rays.clear()
		ally.cd=banner.recover
		ally.lured=false
		fx("bolt",captain.p,MINT,0.26,1,ally.p)
		fx("interrupt",ally.p,MINT,0.31)
	reward_banner("破旗停射")

func order_salvo(foe,leader,lock):
	if leader:
		foe.standard=true
		foe.hp=banner.leader_hp
		foe.maxhp=foe.hp
	foe.salvo=true
	var lure=live_decoy()
	var target=lure.p if lure!=null else lock
	foe.dir=foe.p.direction_to(target)
	if foe.dir==Vector2.ZERO: foe.dir=Vector2.LEFT
	foe.lured=lure!=null
	foe.windup=banner.windup
	for i in ([-1,0,1] if leader else [0]):
		foe.rays.append(foe.dir.rotated(i*banner.spread)*banner.speed)

func raid_order():
	# Use distinct seed bits so inspecting the next encounter never advances either RNG.
	match wave:
		0: return [0,0]
		1: return [BANNER,4] if (hunt_seed & 256)==0 else [1,BANNER]
		2: return [2,5] if (hunt_seed & 512)==0 else [5,2]
		3: return [1 if (hunt_seed & 1024)==0 else 4,2 if (hunt_seed & 2048)==0 else 5,3]
	return []

func plan_raid(style):
	var entries=[]
	var side=-1 if hero.x>CENTER.x else 1
	var vertical=-1 if hero.y>CENTER.y else 1
	var opening=Vector2.ZERO
	match style:
		BANNER:
			var post=Vector2(hero.x+side*banner.offset,clampf(hero.y,FIELD.position.y+banner.spacing+28,FIELD.end.y-banner.spacing-28))
			for i in [0,-1,1]: entries.append([post+Vector2(0,i*banner.spacing),2])
		0:
			# One tightly packed column, good for piercing arrows.
			var line=clampf(hero.y,218,492)
			for i in range(-3,4):
				entries.append([Vector2(CENTER.x+side*(570-abs(i)*16),line+i*37),0])
		1:
			for signum in [-1,1]:
				for i in range(-2,3):
					entries.append([CENTER+Vector2(signum*565,signum*99+i*43),1 if i==0 else 0])
		2:
			var gap=clampi(roundi((hero.x-640)/88.0),-4,4)
			opening=Vector2(640+gap*88,CENTER.y+vertical*238)
			for i in range(-6,7):
				if abs(i-gap)<=1: continue
				entries.append([Vector2(640+i*88,opening.y),3 if abs(i-gap)==2 else 0])
		3:
			var toward=hero-CENTER
			var angle=(toward/Vector2(560,235)).angle() if toward.length()>60 else 0.0
			opening=CENTER+Vector2(560,235)*Vector2.from_angle(angle)
			for i in range(2,19):
				var p=CENTER+Vector2(560,235)*Vector2.from_angle(angle+i*TAU/20)
				entries.append([p,1 if i in [5,15] else 0])
		4:
			# The tips are offset so a single vertical dash doesn't line up both charges.
			var column=clampf(hero.x,320,960)
			opening=Vector2(column-side*246,CENTER.y)
			for s in [-1,1]:
				for i in range(-2,3):
					var p=Vector2(column+s*42+i*54,CENTER.y+s*(194+abs(i)*21))
					entries.append([p,1 if i==0 else 0])
		5:
			# A split flank with the two armored enemies guarding the central lane.
			opening=Vector2(hero.x+side*318,CENTER.y)
			for s in [-1,1]:
				for i in 5:
					var p=opening+Vector2(side*(i*30-50),s*(126+i*27))
					entries.append([p,3 if i==0 else 0])
	return {"entries":entries,"opening":opening,"style":style,"time":TELEGRAPH}

func trip_glade(e,patch_index):
	grass.trigger(self,e,patch_index)

func fixed_caster(e):
	if e.has("king"): return true
	if e.has("clash_pair"): return true
	if e.has("lamp_bandit") or e.has("plume_hawk") or e.has("rope_cutter") or e.has("blind_hound") or e.has("moonlit") or e.has("sawyer") or e.has("eel") or e.has("fire_rat"): return true
	if alley.active and e.has("ram_beast"): return true
	if river.active and e.has("river_archer"): return true
	if dock.active and e.has("bell_striker"): return true
	if maw.active and (e.has("maw_beast") or e.has("maw_food")): return true
	if well.active and (e.has("astrologer") or e.has("orbiting") or e.has("well_fired")): return true
	# Keep the pulled group on the announced knot through the incoming tide.
	if reversal.active and e.get("towed_until",0.0)>elapsed and e.ice<=0: return true
	if e.has("loom_spider"): return true
	if e.has("drummer") or e.has("drum_runner"): return true
	if e.has("scribe") or e.has("beekeeper") or e.has("bamboo_foe") or e.has("kite") or e.has("twin_scythe") or e.has("quarry") or e.has("ice_beast"): return true
	if e.has("puppeteer") or e.has("paper_guard"): return true
	if e.has("cart_escort") or e.has("fire_cart") or e.has("tide_archer") or e.has("wisp") or e.has("pendulum") or e.has("mirror_guard") or e.has("lancer"): return true
	if e.has("panther"): return glade.anchored(e)
	return e.has("reed_archer") or e.has("chime") or e.has("oracle") or e.has("wirer") or (e.has("coil") and coil.anchored(e)) or (e.has("lamp_moth") and lamp.anchored(e))

func direct_wave(dt):
	if bell_kind==RIVER: lantern.tick(dt)
	elif bell_river.notice_left>0: bell_river.fade(dt)
	if bell_roller.notice_left>0: bell_roller.fade(dt)
	if return_stars.flash>0: return_stars.flash=maxf(0.0,return_stars.flash-dt)
	if bell_kind!=WELL and bell_well.notice_left>0: bell_well.fade(dt)
	# Keep the ordinary raid clock running between puppet formations.
	if puppet.active: puppet.tick(self,dt)
	if bell_kind!=SAIL and (bell_sail.notice_left>0 or bell_sail.flash>0): bell_sail.fade(dt)
	if bell_kind!=QUARRY and (bell_quarry.notice_left>0 or bell_quarry.flash>0 or bell_quarry.impact_left>0):
		bell_quarry.fade(dt)
	# The keeper advances its own column in tick_bell. Only fade the result here.
	if lance.echo and not lance.active and lance.notice_left>0: lance.tick(self,dt)
	if bell_kind==GALE:
		gale_echo.fade(dt)
		drift.tick(self,dt)
		return
	if bell_kind==ALLEY:
		wall_echo.notice_left=maxf(0,wall_echo.notice_left-dt)
		rubble.tick(self,dt)
		return
	if alley.active:
		alley.tick(self,dt)
		rubble.tick(self,dt)
		return
	if cart.active:
		cart.tick(self,dt)
		return
	if lance.active and not lance.echo:
		lance.tick(self,dt)
		return
	if rope_span.active:
		rigging.tick(self,dt)
		rope_span.tick(self,dt)
		return
	if saw.active:
		saw_counter.tick(self,dt)
		if bell_kind!=SAW: saw.tick(self,dt)
		return
	if dock.active:
		chimes.tick(dt)
		if bell_kind!=DOCK: dock.tick(self,dt)
		return
	if maw.active:
		feast.tick(self,dt)
		maw.tick(self,dt)
		return
	if well.active:
		sling.tick(self,dt)
		well.tick(self,dt)
		return
	if lake.active:
		lake.tick(self,dt)
		return
	if quarry.active:
		quarry.tick(self,dt)
		return
	if guard.active:
		guard.tick(self,dt)
		return
	if pendulum.active:
		pendulum.tick(self,dt)
		return
	if reed.active:
		if glint.active: glint.tick(self,dt)
		reed.tick(self,dt)
		return
	if wire.active:
		wire.tick(self,dt)
		if coil.active: coil.tick(self,dt)
		return
	if star.active:
		if relic.active: relic.tick(self,dt)
		star.tick(self,dt)
		if burrow.active: burrow.tick(self,dt)
		return
	if imprint.echo and not imprint.active and imprint.notice_left>0: imprint.fade(dt)
	if imprint.active and not imprint.echo:
		imprint.tick(self,dt)
		return
	if roller.active and bell_kind!=ROLLER:
		bank.fade(dt)
		var entering=roller.phase=="charge"
		roller.tick(self,dt)
		if entering and roller.phase=="stun": bank.reinforce(self)
		return
	if powder.active:
		kegs.tick(self,dt)
		powder.tick(self,dt)
		return
	if market.active:
		lamplight.tick(self,dt)
		market.tick(self,dt)
		return
	if silent.active:
		howl.tick(dt)
		silent.tick(self,dt)
		return
	if marsh.active:
		marsh_surge.tick(dt)
		marsh.tick(self,dt)
		return
	if gale.active:
		gale.tick(self,dt)
		drift.tick(self,dt)
		return
	if river.active:
		lantern.tick(dt)
		river.tick(self,dt)
		return
	if shoal.active:
		ripple.tick(dt)
		shoal.tick(self,dt)
		return
	if honey.active:
		honey.tick(self,dt)
		return
	if twin.active:
		twin.tick(self,dt)
		return
	if sail.active:
		sail.tick(self,dt)
		return
	if cave.active:
		cave.tick(self,dt)
		if brute.active: brute.tick(self,dt)
		return
	if outpost.active:
		outpost.tick(self,dt)
		if thief.active: thief.tick(self,dt)
		return
	if stage.id:
		if reversal.active:
			reversal.tick(self,dt)
			tow_assist.tick(self,dt)
			if tow.active: tow.tick(self,dt)
		stage.tick(self,dt)
		return
	if wave==0 and not trial_day and not free_build.active: hare.tick(self)
	if spiders.active:
		spiders.tick(self,dt)
		return
	if plumes.active:
		pluck.tick(dt)
		plumes.tick(self,dt)
		return
	if eclipse.active:
		eclipse_reply.tick(dt)
		eclipse.tick(self,dt)
		return
	if tomb.active:
		soul.tick(dt)
		tomb.tick(self,dt)
		return
	if resin.active:
		resin.tick(self,dt)
		sap.tick(self,dt)
		return
	if mist.active:
		bloom.fade(dt)
		mist.tick(self,dt)
		return
	if drum.active:
		drum.tick(self,dt)
		return
	if bamboo.active:
		bamboo.tick(self,dt)
		return
	if mill.active:
		mill.tick(self,dt)
		return
	if glade.active:
		if night.king.active:
			night.king.tick(self,dt)
			return
		grass.tick(self,dt)
		if grass_wire.active: grass_wire.tick(self,dt)
		glade.tick(self,dt)
		if wisp.active: wisp.tick(self,dt)
		return
	if ferry.active:
		ferry.tick(self,dt)
		if lamp.active: lamp.tick(self,dt)
		return
	if wave==4: return
	if raid.is_empty():
		if raid_index>=RAID_TIMES[wave].size() or elapsed<RAID_TIMES[wave][raid_index]: return
		raid=plan_raid(raid_order()[raid_index])
		raid_index+=1
		next_spawn=elapsed+TELEGRAPH+0.8
		play_fx("warning")
		return
	raid.time-=dt
	if raid.time>0: return
	if raid.style==BANNER and hero.distance_to(raid.entries[0][0])<160:
		reward_banner("抢占金旗")
		raid={}
		return
	for mark in raid.entries:
		if enemies.size()>=MOB_LIMIT: break
		# Cancel endangered spawn sites instead of silently moving them.
		if hero.distance_to(mark[0])<160: continue
		var foe=spawn(mark[1],mark[0])
		if raid.style==BANNER:
			order_salvo(foe,mark[0]==raid.entries[0][0],hero)
			banner_notice="击杀、冻结或打断旗手    /    阻止齐射，刷新技能"
			banner_until=elapsed+banner.windup
		if foe.k==0: foe.speed*=1.34
		if foe.k==1: foe.cd=0.65
		if foe.k==3:
			foe.slam=Vector2.ZERO
			foe.cd=0.4
		fx("ring",mark[0],RED,0.21,27)
	raid={}

func spawn_pack():
	var rate = 1.03-wave*0.113-minf(0.26,elapsed*0.01)
	next_spawn = elapsed + (2.7 if boss!=null else rate)
	if enemies.size()>=MOB_LIMIT: return
	var n = 2 + int(wave>=2) + int(elapsed>17)
	if stage.id or reed.active or cave.active or sail.active or twin.active or imprint.active or (roller.active and bell_kind!=ROLLER) or honey.active or shoal.active or river.active or market.active or silent.active or marsh.active or powder.active or rope_span.active or (saw.active and bell_kind!=SAW) or (gale.active and bell_kind!=GALE) or star.active or wire.active or (alley.active and bell_kind!=ALLEY) or cart.active or lance.active or guard.active or quarry.active or lake.active or well.active or maw.active or (plumes.active and plumes.phase!="idle") or (eclipse.active and eclipse.phase!="idle") or (tomb.active and tomb.phase!="idle") or (dock.active and bell_kind!=DOCK): n-=1
	if hunt.reserved>0:
		var paid=mini(n,hunt.reserved)
		hunt.reserved-=paid
		n-=paid
	if outpost.active: n-=int(outpost.rules.fewer_reinforcements)
	if boss!=null: n=2
	if n<=0: return
	if reed.active:
		var count=reed.reinforce(self)
		if count>0:
			# Early packs contain a single mob. Spend the following slot as well.
			next_spawn=elapsed+rate*count/float(n)
			return
	if free_build.active:
		waves.pack(self,n,rate)
		return
	for i in mini(n,MOB_LIMIT-enemies.size()):
		var origin = CENTER+Vector2(605,290)*Vector2.from_angle(encounter_rng.randf()*TAU)
		if origin.distance_to(hero)<245: origin = CENTER*2-origin
		var roll=encounter_rng.randf()
		var k=0
		if (elapsed>9 or wave>0) and roll<0.13: k=1
		elif wave>=1 and roll<0.25: k=2
		elif wave>=2 and roll<0.36 and boss==null: k=3
		if boss!=null: k=0
		spawn(k,origin)

func charge_length(p,dir,distance=CHARGE_DISTANCE):
	for i in 2:
		if absf(dir[i])<0.0001: continue
		var edge=FIELD.end[i] if dir[i]>0 else FIELD.position[i]
		distance=minf(distance,(edge-p[i])/dir[i])
	return maxf(0,distance)

func can_lure(e):
	return e.k!=BOSS or mirror!=null or queen or e.pattern%3!=2 or next_bell() not in [0,IMPRINT]

func slam_available():
	if not night.hammer.can_raise(self): return false
	for foe in enemies:
		if foe.k==3 and foe.hp>0 and foe.windup>0: return false
	return true

func in_slam(point):
	return hero.distance_squared_to(point)<=SLAM_RADIUS*SLAM_RADIUS

func strike_ground(point):
	fx("slam",point,Color("ffa25a"),0.32,SLAM_RADIUS)
	play_fx("thud")
	if in_slam(point): hurt("重甲落锤",point-hero)

func start_bell(e,target):
	bell_kind=next_bell()
	bell_index+=1
	if bell_kind==POWDER:
		bell_windup=bell_powder.begin(self,target)
	elif bell_kind==SAW:
		bell_windup=bell_saw.begin(self,target)
	elif bell_kind==TOMB:
		bell_windup=bell_tomb.begin(self,target)
	elif bell_kind==DOCK:
		chimes.clear()
		bell_windup=bell_dock.begin(self,target)
	elif bell_kind==GALE:
		drift.clear()
		gale_echo.clear()
		bell_windup=bell_gale.begin(self,target)
	elif bell_kind==ALLEY:
		rubble.clear()
		wall_echo.clear()
		bell_windup=bell_alley.begin(self,target)
	elif bell_kind==ROLLER:
		bell_roller.clear()
		bank.clear()
		var turn=floori(float(bell_index-1)/maxi(1,bell_roads.size()))
		bell_windup=roller.begin_echo(self,turn)
	elif bell_kind==RIVER:
		lantern.clear()
		river_echo.clear()
		bell_windup=bell_river.begin(self,target)
	elif bell_kind==WELL:
		return_stars.clear()
		bell_windup=bell_well.begin(self,target)
	elif bell_kind==IMPRINT:
		bell_windup=imprint.begin_bell(self)
	elif bell_kind==QUARRY:
		bell_windup=bell_quarry.begin(self,target)
	elif bell_kind==SAIL:
		bell_windup=bell_sail.begin(self,target)
	elif bell_kind==LANCE:
		bell_windup=lance.begin_bell(self)
	elif bell_kind==WIRE:
		bell_windup=wire.begin_bell(self,target)
	elif bell_kind==STAR:
		bell_windup=bell_star.begin(self,target)
	elif bell_kind==CAVE:
		bell_echo.begin(self,target)
		bell_windup=bell_lanes.rules.windup
	elif bell_kind==Outpost.FLAG:
		bell_post.begin(self)
		bell_windup=bell_post.windup
	else:
		bell_lanes.begin(self,bell_kind,target)
		bell_windup=bell_lanes.windup
	e.windup=bell_windup

func on_bell_capture():
	# A drill can count the capture even when its first arrow kills the keeper.
	pass

func tick_bell(e,dt):
	# Each effect owns its lock and release. Never fall through to the charge
	# branch when a bell has an empty ray list, including on early capture.
	var done=false
	var resolved=false
	if bell_kind==POWDER:
		done=bell_powder.tick(self,dt)
		resolved=done
	elif bell_kind==SAW:
		done=bell_saw.tick(self,dt)
		resolved=done
	elif bell_kind==TOMB:
		done=bell_tomb.tick(self,dt)
		resolved=done
		if done: bell_tomb.clear(self)
	elif bell_kind==DOCK:
		done=bell_dock.tick(self,dt)
		resolved=done
		if done: clear_dock_echo()
	elif bell_kind==GALE:
		done=bell_gale.tick(self,dt)
		resolved=done
		if done: drift.clear()
	elif bell_kind==ALLEY:
		done=bell_alley.tick(self,dt)
		resolved=done
		if done: wall_echo.finish(self)
	elif bell_kind==ROLLER:
		var last=roller.phase
		roller.tick(self,dt)
		if last=="charge" and roller.phase=="stun": bell_roller.arm(self)
		done=roller.phase=="idle"
		resolved=done
		if done:
			roller.begin(false)
			bank.clear()
			if not bell_roller.broken:
				bell_roller.clear()
				bell_roller.notice="错过反击 · 留意下次墙靶"
				bell_roller.notice_left=bell_roller.rules.notice
	elif bell_kind==RIVER:
		done=bell_river.tick(self,dt)
		resolved=done
	elif bell_kind==WELL:
		return_stars.tick(self,dt)
		done=bell_well.tick(self,dt)
		resolved=done
	elif bell_kind==IMPRINT:
		imprint.tick(self,dt)
		done=imprint.phase=="idle"
		resolved=done or imprint.phase=="flash"
	elif bell_kind==QUARRY:
		done=bell_quarry.tick(self,dt)
		resolved=done
	elif bell_kind==SAIL:
		done=bell_sail.tick(self,dt)
		resolved=done
	elif bell_kind==LANCE:
		lance.tick(self,dt)
		done=lance.phase=="idle"
		resolved=done
		if done:
			lance.active=false
			if lance.breaks>0:
				# Three visual trails, one indirect hit. Apply new weakness after impact.
				damage(e,lance.rules.echo_damage,false,lance.owner)
				e.weak=maxf(e.weak,lance.rules.echo_weak)
				fx("ring",e.p,MINT,0.3,e.r+24)
				fx("note",e.p,MINT,0.65,0,Vector2.ZERO,0,0,"破阵反击")
				play_fx("parry")
	elif bell_kind==WIRE:
		done=wire.tick_bell(self,dt)
		resolved=done
	elif bell_kind==STAR:
		done=bell_star.tick(self,dt)
		resolved=done
	elif bell_kind==CAVE:
		done=bell_echo.tick(self,dt)
		resolved=done
	elif bell_kind==Outpost.FLAG:
		if bell_post.tick(self,dt): on_bell_capture()
		done=bell_post.phase=="idle"
		resolved=done or bell_post.phase=="held"
	else:
		bell_lanes.tick(self,dt)
		done=bell_lanes.id==0
		resolved=not bell_lanes.warning
	if e.windup>0:
		e.windup=maxf(0.00001,e.windup-dt)
		if resolved or done:
			e.windup=0.0
			e.lured=false
			e.pattern+=1
			e.cd=1.08 if boss_enraged else 1.6
	if done: bell_kind=0

func start_warning(e,dir,lured=false,lock_point=null):
	if e.k==BOSS: play_fx("weave" if queen else "bell")
	e.lured=lured
	e.windup=0.74 if e.k!=2 else 0.58
	e.dir=dir if dir!=Vector2.ZERO else Vector2.DOWN
	# Lock the telegraphed pattern until it fires, even across the half-health threshold.
	e.rays=[]
	if e.k==BOSS and queen:
		var count=3 if boss_enraged else 2
		if not lured and e.pattern%2==1:
			var lead=e.p.direction_to(bound(hero+walking.normalized()*200))
			if lead!=Vector2.ZERO: e.dir=lead
		for i in range(-count,count+1): e.rays.append(e.dir.rotated(i*0.36)*310)
	elif e.k==Hunt.PRIEST:
		hunt.relight(self)
		for i in range(-2,3): e.rays.append(e.dir.rotated(i*0.21)*213)
	elif e.k==2:
		e.rays.append(e.dir*205)
		e.erase("ember_owner")
		if uses_night_arrows() and glade.active and not e.has("night_elite") and not e.has("volley_guard") and not e.has("salvo"):
			e.ember_owner=current()
	elif e.k==BOSS and e.pattern%3==1:
		for i in range(-3,4): e.rays.append(e.dir.rotated(i*0.18)*236)
	elif e.k==BOSS and e.pattern%3==2:
		# At the mob cap keep the normal ring telegraph. Never spawn a partial column.
		if next_bell() and (next_bell()!=LANCE or enemies.size()+lance.marked.size()<=MOB_LIMIT):
			start_bell(e,hero if lock_point==null else lock_point)
			return
		var n=18 if boss_enraged else 12
		for i in range(1,n): e.rays.append(e.dir.rotated(i*TAU/n)*155)

func update_enemy(e,dt,lure):
	if e.has("knot") or fixed_caster(e) or brute.anchored(e): e.push=Vector2.ZERO
	if e.push.length_squared()>0.1:
		if e.windup<=0 and e.charge<=0:
			var previous=e.p
			var impulse=e.push
			var shift=impulse*minf(1,dt*24)
			e.p=bound(e.p+shift)
			e.push-=shift
			night.creatures.sweep.trap.moved(self,e,previous,impulse)
			if e.hp<=0: return
		else: e.push=Vector2.ZERO
	e.hurt-=dt
	e.immune-=dt
	e.ice-=dt
	e.weak-=dt
	if e.frost>0 and not free_build.ranks.is_empty():
		e.slow_left=e.get("slow_left",0.0)-dt
		if e.slow_left<=0:
			e.frost=0
			e.erase("frost_turn")
			e.erase("frost_until")
			e.slow_factor=1.0
	if e.burn>0:
		e.burn-=dt
		e.dot-=dt
		if e.dot<=0:
			damage(e,(5.0 if free_build.ranks.is_empty() else night.rules.burn_tick)*power,false,e.fire_owner)
			e.dot=0.5
	if e.mark>0:
		e.mark-=dt
		if e.mark<=0: explode(e)
	if e.has("king"): return
	if e.has("lamp_bandit") or e.has("plume_hawk") or e.has("rope_cutter") or e.has("blind_hound") or e.has("moonlit") or e.has("sawyer") or e.has("eel") or e.has("fire_rat"): return
	if alley.active and e.has("ram_beast"): return
	if river.active and e.has("river_archer"): return
	if dock.active and e.has("bell_striker"): return
	if maw.active and (e.has("maw_beast") or e.has("maw_food")): return
	if well.active and (e.has("astrologer") or e.has("orbiting") or e.has("well_fired")): return
	if e.has("drummer") or e.has("drum_runner"): return
	if e.has("scribe") or e.has("beekeeper") or e.has("loom_spider") or e.has("puppeteer") or e.has("paper_guard"): return
	if e.hp<=0 or e.has("bamboo_foe") or e.has("ice_beast") or e.has("quarry") or e.has("knot") or e.has("kite") or e.has("twin_scythe") or e.has("cart_escort") or e.has("fire_cart") or e.has("tide_archer") or e.has("pendulum") or e.has("mirror_guard") or e.has("lancer"): return
	if e.has("lamplighter"):
		ferry.enemy(self,e,dt)
		return
	if mirror!=null and e.k==BOSS:
		mirror.tick(self,dt,lure)
		return
	if e.has("hare"):
		hare.run(self,dt)
		return
	var lured=lure!=null and can_lure(e)
	var target=lure if lured else hero
	var d = target-e.p
	var dir = d.normalized()
	var dist = d.length()
	if alley.active and e.k==0: dir=rubble.steer(self,e,target,dir)
	if e.k<BOSS and thread_anchor!=null and thread_anchor.distance_squared_to(hero)>silk.width*silk.width and e.get("thread_id",-1)!=swaps and on_thread(e):
		e.thread_id=swaps
		e.bound_until=elapsed+Book.actions.snare
		interrupt_attack(e,Book.COLORS[SILK])
		fx("note",e.p,Book.COLORS[SILK],0.46,0,Vector2.ZERO,0,0,"绊住")
		if e.has("thief"):
			thief.snare(self,e)
			return
	if e.has("crystal"):
		brute.enemy(self,e,dt,lure)
		return
	# Recovery and weakness share the same clock, even while frozen.
	if e.has("burrow") and burrow.enemy(self,e,dt): return
	if e.has("coil") and coil.enemy(self,e,dt): return
	if e.has("lamp_moth") and lamp.enemy(self,e,dt): return
	if e.has("panther") and glade.enemy(self,e,dt): return
	if e.has("wisp") and wisp.enemy(self,e,dt): return
	if e.has("clash_pair") or e.get("bound_until",0)>elapsed or (e.ice>0 and e.k!=BOSS):
		# Immobilisation cannot keep a returning mouse across the save boundary.
		if e.get("mouse_returned",false) and elapsed>=e.mouse_deadline:
			night.creatures.update(self,e,dt,target,lured,0.0)
		return
	if e.has("thorn_run") and hunt.run_vine(self,e,dt): return
	if e.has("wirer"): return
	if e.has("oracle"):
		star.enemy(self,e,dt)
		return
	if e.has("reed_archer"):
		reed.enemy(self,e,dt)
		return
	if e.has("chime"):
		cave.enemy(self,e,dt)
		return
	if e.has("valve"):
		valve.enemy(self,e,dt)
		return
	if e.has("thief"):
		thief.enemy(self,e,dt)
		return
	if e.has("crab"):
		crab.enemy(self,e,dt)
		return
	var speed=e.speed
	if e.frost>0: speed*=e.get("slow_factor",0.72)
	if e.k==0 and elapsed<night.web.until: speed=night.web.slow(self,e,speed)
	# Pause the countdown of the next attack, never a live warning.
	# Keeping the remaining cooldowns avoids a synchronized volley on release.
	var hold_for_arrow=e.k==1 and night.active and night.creatures.heal_cut.teaching(self)
	if e.k in [1,2,3] and e.windup<=0 and e.charge<=0 and (hold_for_arrow or night.creatures.wings.busy(self) or night.clash.hold_warnings() or night.king.hold_warnings() or night.director.king_lead(self)):
		e.cd=maxf(e.cd,dt)
	else: e.cd-=dt
	if e.has("species"):
		night.creatures.update(self,e,dt,target,lured,speed)
		return
	if e.has("breed"):
		foes.update(self,e,dt,target,lured)
		return
	# Hold the archer only until its first aim. A retreat can still pull
	# it out of range, and a decoy can still turn the shot.
	if e.has("arrow_archer") and e.windup<=0:
		if e.cd>0: return
		if dist>=560: e.erase("arrow_archer")
	# The second charger waits for a fresh target. Once telegraphed,
	# both attacks use the ordinary locked path, cooldown and counters.
	if e.get("duo_order",0)==2 and e.pattern==0 and e.windup<=0 and e.charge<=0:
		if elapsed>=e.duo_at:
			start_warning(e,dir,lured,target)
			play_fx("raise")
		return
	var was_charging=e.charge>0
	if e.k==BOSS and bell_kind:
		# The approach is a positioning cue, not another body charge.
		var stepping=bell_kind in [ALLEY,GALE,DOCK,TOMB,SAW,POWDER] or (bell_kind==IMPRINT and imprint.phase=="step")
		tick_bell(e,dt)
		if stepping or e.hp<=0: return
	elif e.has("moth") and trial.seeking(e,elapsed):
		trial.fly(self,e,dt,lure)
	elif e.charge>0:
		var travel=minf(e.charge,CHARGE_SPEED*dt)
		var finish=bound(e.p+e.dir*travel)
		if e.k==1 and grass_wire.left>0 and grass_wire.intercept(self,e,finish):
			if e.has("duo_order"): end_double_charge(e)
			return
		if e.k==1 and night.active: night.fire_charge.travel(self,e,finish)
		e.charge-=travel
		e.p=finish
		if e.charge<=0 and e.has("fire_origin"): night.fire_charge.clear(e)
		if e.charge<=0 and e.has("duo_order"): end_double_charge(e)
	elif e.windup>0:
		e.windup-=dt
		if e.windup<=0:
			if e.k==Hunt.TRAPPER:
				hunt.raise_thorns(self)
				play_fx("thud")
			elif e.has("slam"):
				var first=night.hammer.enabled(self,e)
				if first: night.hammer.strike(self,e)
				# Even lethal feedback cannot cancel a hammer already on the ground.
				strike_ground(e.slam)
				if first and night.active: night.hammer.discharge(self,e)
			elif e.rays.is_empty():
				e.charge=charge_length(e.p,e.dir)
			else:
				if e.get("standard",false):
					banner_notice="侧移躲开齐射    /    弹反、假身或雷柱拦下金尾弹可刷新技能"
					banner_until=elapsed+1.5
				for ray in e.rays:
					projectile(e.p,ray)
					if e.has("salvo"): shots.back().gold_tail=true
					elif e.has("ember_owner") and e.rays.size()==1 and not e.has("volley_guard"):
						shots.back().ember_owner=e.ember_owner
						# A short recovery gives a prompt return a chance to
						# reach the shooter before it strafes off its own line.
						e.bow_rest=elapsed+night.fox_return.rules.recovery
						if e.has("fox_lane") and e.pattern==0: shots.back().fox_lane=true
						if e.has("arrow_archer"): shots.back().arrow_archer=true
						if e.get("ember_intro",false) and e.pattern==0: shots.back().ember_intro=true
				e.erase("arrow_archer")
				e.erase("ember_owner")
				if e.k==2 and e.has("volley_guard"): night.crossfire.release(e)
				e.erase("salvo")
				e.erase("standard")
			e.pattern+=1
			e.cd= (1.08 if boss_enraged else 1.6) if e.k==BOSS else 3.35
			if e.k==BOSS and queen: e.cd=1.84 if boss_enraged else 2.52
			if e.k==Hunt.TRAPPER: e.cd=4.0
	elif e.k==3 and e.has("slam") and e.pattern==0 and e.cd<=0 and dist<SLAM_REACH+SLAM_RADIUS-12 and slam_available():
		# A single locked strike per formation guard. Lures only affect initial aim.
		if not night.crossfire.aim(self,e,target,lured):
			e.slam=bound(e.p+d.limit_length(SLAM_REACH))
			e.dir=dir
			e.windup=SLAM_WINDUP
			e.push=Vector2.ZERO
			play_fx("raise")
	elif e.cd<=0 and e.k>BOSS and dist<660:
		start_warning(e,dir,lured)
		if e.k==Hunt.TRAPPER: hunt.lock_trap(self,target)
	elif e.cd<=0 and ((e.k==1 and dist<335) or (e.k==2 and dist<560 and (not e.has("volley_guard") or not night.crossfire.waiting(self,e))) or e.k==BOSS):
		start_warning(e,dir,lured,target)
	else:
		if e.k==2 and elapsed<e.get("bow_rest",0.0): dir=Vector2.ZERO
		elif e.k==2 and dist<375: dir=dir.orthogonal()*0.42
		e.p+=dir*speed*dt
		if e.k!=0: e.p=bound(e.p)
	if e.k==BOSS and bell_kind in [ALLEY,GALE,DOCK,TOMB,SAW,POWDER]: return
	if e.p.distance_to(hero)<e.r+PLAYER_RADIUS:
		if elapsed>=e.get("contact_after",0): hurt("守墓兽" if e.has("tomb_slot") else ("冲锋" if was_charging else "触碰敌人"),e.p-hero)
		if e.k!=BOSS and not was_charging and e.windup<=0 and e.charge<=0: e.p+=hero.direction_to(e.p)*14

func step(dt):
	if ferry.active: ferry.dashing=dash>0
	elapsed+=dt
	survived+=dt
	tick_effects(dt)
	for i in range(drops.size()-1,-1,-1):
		var d=hero.distance_to(drops[i])
		if d<18:
			drops.remove_at(i)
			gems+=1
		elif d<160 or elapsed>27: drops[i]=drops[i].move_toward(hero,480*dt)
	invul-=dt
	dash_cd-=dt
	card_cd-=dt
	if free_build.active: other_card_cd=maxf(0,other_card_cd-dt)
	mask_cd-=dt
	hit_left-=dt
	shaken-=dt
	flash-=dt
	announcement-=dt
	stage_notice-=dt
	attack_cd-=dt
	attacking-=dt
	moving=walking.length()>0
	if moving: look=walking.normalized()
	var old_pos=hero
	if dash>0:
		dash-=dt
		fx("trail",hero,HUES[current()],0.16,12)
		effects.back().mask=current()
		effects.back().flip=aim.x<0
		hero+=dash_dir*dt*hunter.dash_speed
		if dash_owner==FOX and night.paths.FIRST in growth.owned[FOX]: night.paths.dash_step(self,old_pos,bound(hero))
		if brute.foe!=null: brute.dash(self,old_pos,bound(hero))
		if pendulum.active: pendulum.cut(self,old_pos,bound(hero),PLAYER_RADIUS,dash_owner,"冲刺")
		if reversal.valid(): reversal.cut(self,old_pos,bound(hero),PLAYER_RADIUS,dash_owner,"冲刺")
		if wire.phase=="live": wire.dash(self,old_pos,bound(hero))
		if reed.active: reed.dash(self,old_pos,bound(hero))
	else:
		var pace=resin.slow(self) if resin.active else 1.0
		if night.web.active(self) and night.web.contains(hero): pace=minf(pace,night.web.rules.hunter)
		hero+=walking.normalized()*dt*hunter.walk_speed*free_build.speed()*pace
	hero=bound(hero)
	if alley.active: hero=rubble.move_hunter(self,old_pos,hero)
	if uses_night_arrows() and night.creatures.heal_cut.lamp!=null: night.creatures.heal_cut.cross(self,old_pos)
	if dash<=0 and resonant_start!=null:
		finish_resonance(resonant_start,hero)
		resonant_start=null
	if dash<=0 and not dash_cast.is_empty():
		pursuit_entry(dash_cast.mask,Book.actions.double_power if dash_cast.plus else Book.actions.pursuit_power)
		dash_cast={}
	moving=hero.distance_squared_to(old_pos)>0.001
	var distance=hero.distance_to(old_pos)
	if moving: stride_distance+=distance
	if bond.enabled:
		traits.tick(self,dt,distance)
		bond.tick(self,dt)
	# Finish crossings before the archer advances, just like a dash.
	if free_build.active:
		partner_attack.tick(self,dt)
		crow_links.tick(self,dt)
		fox_links.tick(self,dt)
		wolf_links.tick(self,dt)
		growth.tick(self,dt)
	if blade.phase!="idle": blade.tick(self,dt)
	if queued_card and card_cd<=0: cast_card()
	if trial_day: trial.tick(self,dt)
	if hunt.route: hunt.tick(self,dt)
	if night.active: night.director.tick(self,dt)
	direct_wave(dt)
	if elapsed>=next_spawn:
		if night.active: night.director.pack(self)
		else: spawn_pack()
	choose_aim()
	if attack_cd<=0:
		# Failed auto-aim retries used to be identified by a short cooldown.
		# A stacked attack speed can now fire a real swing just as quickly.
		attack_fired=false
		var overshoot=attack_cd if free_build.active and attack_cd>-dt else 0.0
		attack_cd=attack(current(),hero,aim,combo,1.0,buff if elapsed<buff_end else -1,buff_plus,manual,next_weapon())
		if attack_fired:
			attack_cd=maxf(0,attack_cd+overshoot)
			var m=current()
			# If a different third strike takes this shot, keep the opener for the next one.
			if not mastery_ready() or masteries[m]==forms[m]: opener_pending[m]=false
			if masteries[m]:
				strikes[m]=(strikes[m]+1)%int(MaskPass.rules.mastery_interval)
			combo+=1
			attacking=SWING_TIME
			swing_dir=aim
	if wind_evo.kind!=0:
		var gust_fire=wind_evo.kind==2 and elements_tool.gust_active
		wind_evo.tick(self,dt)
		if gust_fire: elements_tool.extend_gust(wind_evo.p,wind_evo.kind==0)
	update_zones(dt)
	if not free_build.ranks.is_empty():
		night.thunder.tick_wire(self,dt)
		night.paths.tick(self,dt)
		night.forms.tick(self,dt)
	elements_tool.tick(self,dt)
	update_shots(dt)
	if bell_kind==ALLEY: wall_echo.release(self)
	if alley.active: rubble.respond(self)
	if boss!=null and not boss_enraged and boss.hp<boss.maxhp*0.5:
		boss_enraged=true
		stage_notice=1.7
		shaken=0.18
		fx("ring",boss.p,RED,0.65,330)
		play_fx("boom")
		boss.speed*=1.35
	var lure = null
	for z in zones:
		if z.k=="bait": lure=z.p
	if queen and boss!=null: loom.tick(self,dt,lure)
	if night.clash.phase!="idle": night.clash.tick(self,dt,lure)
	if uses_night_web(): night.web.begin_step(self)
	for i in enemies.size():
		var e=enemies[i]
		if e.hp<=0: continue
		var before=e.p
		update_enemy(e,dt,lure)
		if alley.active and e.hp>0 and not is_same(e,alley.foe): e.p=rubble.slide(self,before,e.p,e.r)
		if e.has("knot") or fixed_caster(e) or (e.has("crystal") and brute.phase!="chase"): continue
		for j in i:
			var other=enemies[j]
			if other.has("knot") or fixed_caster(other) or (other.has("crystal") and brute.phase!="chase"): continue
			var diff=e.p-other.p
			var size=e.r+other.r
			if diff.length_squared()<size*size:
				var offset=diff.normalized()*(size-diff.length())*0.22
				if e.k!=BOSS and e.windup<=0 and e.charge<=0 and e.get("crab_phase","chase")=="chase": e.p+=offset
				if other.k!=BOSS and other.windup<=0 and other.charge<=0 and other.get("crab_phase","chase")=="chase": other.p-=offset
	if alley.active and not alley.pieces.is_empty():
		# Separation can push either member of a crowd back into a slab.
		for e in enemies:
			if e.hp>0 and not is_same(e,alley.foe): e.p=rubble.slide(self,e.p,e.p,e.r)
	if bell_kind in [GALE,DOCK,SAW,POWDER] and (hp<=0 or boss==null or boss.hp<=0):
		if bell_kind==POWDER: bell_powder.clear(self)
		elif bell_kind==SAW: clear_saw_echo()
		elif bell_kind==DOCK: clear_dock_echo()
		else: clear_gale_echo()
		bell_kind=0
		if boss!=null:
			boss.windup=0.0
			boss.lured=false
	if bell_kind==ALLEY and (hp<=0 or boss==null or boss.hp<=0):
		clear_alley_echo()
		bell_kind=0
		if boss!=null:
			boss.windup=0
			boss.lured=false
	if (bell_kind==ROLLER or bell_roller.notice_left>0 or bell_roller.broken) and (hp<=0 or boss==null or boss.hp<=0):
		clear_roller_echo()
		if bell_kind==ROLLER:
			bell_kind=0
			if boss!=null:
				boss.windup=0.0
				boss.lured=false
	if (bell_kind==RIVER or bell_river.notice_left>0) and (hp<=0 or boss==null or boss.hp<=0):
		clear_river_echo()
		if bell_kind==RIVER:
			bell_kind=0
			if boss!=null:
				boss.windup=0.0
				boss.lured=false
	if bell_kind==WELL and (hp<=0 or boss==null or boss.hp<=0):
		bell_well.clear(self)
		return_stars.clear()
		bell_kind=0
		if boss!=null:
			boss.windup=0.0
			boss.lured=false
	if imprint.echo and (hp<=0 or boss==null or boss.hp<=0):
		imprint.begin(false)
		if bell_kind==IMPRINT:
			bell_kind=0
			if boss!=null:
				boss.windup=0
				boss.lured=false
	if bell_forge.active and (hp<=0 or boss==null or boss.hp<=0):
		bell_lanes.clear()
		bell_kind=0
		if boss!=null:
			boss.windup=0
			boss.lured=false
	if boss!=null and (hp<=0 or boss.hp<=0) and (bell_kind==QUARRY or bell_quarry.notice_left>0 or bell_quarry.flash>0 or bell_quarry.impact_left>0):
		bell_quarry.clear()
		if bell_kind==QUARRY:
			bell_kind=0
			boss.windup=0
			boss.lured=false
	if boss!=null and (hp<=0 or boss.hp<=0) and (bell_kind==SAIL or bell_sail.notice_left>0 or bell_sail.flash>0):
		bell_sail.clear()
		if bell_kind==SAIL:
			bell_kind=0
			boss.windup=0
			boss.lured=false
	if bell_kind==LANCE and (hp<=0 or boss.hp<=0):
		lance.begin(false)
		bell_kind=0
		boss.windup=0
	# Finish nested damage and growth effects before resolving a twin kill.
	if tomb.active and soul.pending and hp>0: soul.resolve(self)
	if bell_kind==TOMB and (hp<=0 or boss==null or boss.hp<=0):
		bell_tomb.clear(self)
		bell_kind=0
		if boss!=null: boss.windup=0
	enemies=enemies.filter(func(e):return e.hp>0)
	if night.king.active and not night.active:
		night.king.resolve(self)
		return
	if night.active:
		if night.king.active: night.king.resolve_hunt(self)
		if hp<=0 or elapsed>=night.rules.duration-0.000001:
			night.finish(self)
		else:
			night.loot.tick(self,dt)
			night.resolve(self)
		return
	if hp<=0 or (boss!=null and boss.hp<=0):
		win=hp>0
		if free_build.active:
			finish_wave()
			return
		mode="end"
		record_run()
		play_fx("ready" if win else "boom")
	elif elapsed>=30 and boss==null: finish_wave()
	elif free_build.active: free_build.draft(self)

func record_run():
	prior_result={}
	prior_best=false
	if not last_result.is_empty() and last_result.seed==hunt_seed and last_result.day==trial_day and last_result.get("pool",Book.LEGACY)==pool_size and last_result.get("weighted",false)==weighted_draft:
		prior_result=last_result
	elif trial_day and daily_best.get("day")==trial_day and daily_best.get("pool",Book.LEGACY)==pool_size and daily_best.get("weighted",false)==weighted_draft:
		prior_result=daily_best
		prior_best=true
	last_result=Trial.summary(self)
	medals=ledger.collect(last_result)
	new_record=trial_day!=0 and (daily_best.get("day",0)<=trial_day or trial_day==Trial.today()) and Trial.beats(last_result,daily_best)
	if new_record: daily_best=last_result


