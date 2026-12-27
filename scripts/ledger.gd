extends RefCounted
const Trial=preload("res://scripts/trial.gd")
const Book=preload("res://scripts/card_book.gd")
const PAIRS=[[0,1],[0,2],[0,3],[1,2],[1,3],[2,3]]
const LETTERS="23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
const MAX_LENGTH=14
const EXTENDED=48
const SHELL=1
const THIEF=2
const VALVE=4
const STAR=8
const NO_BRUTE=16
const CAVE_GROUP=21
const BRUTE_CAVE_GROUP=24
const BRUTE_OTHER_GROUP=27
const BURROW_GROUP=30
const COIL_GROUP=31
const GLINT_GROUP=21
const GLADE=4
const NO_LAMP=8
const WISP=16
var records={}
var elite=[]
var duo=[]
var lanterns=false

static func slot(pair,queen):
	return PAIRS.find([pair.min(),pair.max()])*2+int(queen)

func save():
	return {"records":records,"elite":elite,"duo":duo,"lanterns":lanterns}

func restore(data):
	if not data is Dictionary: return
	lanterns=data.get("lanterns") is bool and data.lanterns
	var source=data.get("records")
	if not source is Dictionary: return
	for i in 12:
		var r=source.get(i)
		if not Trial.valid_result(r) or r.day or not r.win or r.wave!=4 or r.hp<=0: continue
		if slot(r.pair,r.get("queen",false))!=i: continue
		records[i]=r
		if data.get("elite") is Array and data.elite.has(i): elite.append(i)
		if data.get("duo") is Array and data.duo.has(i): duo.append(i)

func collect(r):
	if not r.win or r.wave!=4 or r.hp<=0: return ""
	if r.day:
		if r.lit==8 and not lanterns:
			lanterns=true
			return "八灯破晓"
		return ""
	var i=slot(r.pair,r.get("queen",false))
	var tags=PackedStringArray()
	if not records.has(i) or Trial.beats(r,records[i]):
		tags.append("首胜" if not records.has(i) else "新纪录")
		records[i]=r.duplicate(true)
	if r.get("bonus",false) and not elite.has(i):
		elite.append(i)
		tags.append("斩将")
	if r.cards.size()==2 and r.get("reserve",r.cards).size()==2 and not duo.has(i):
		duo.append(i)
		tags.append("双牌")
	return " · ".join(tags)

func rank_name():
	if records.size()==12: return "十二月影"
	if lanterns: return "八灯行者"
	if elite.size()>=3: return "林间破阵者"
	if duo.size()>=3: return "双刃行者"
	if records.size()>=1: return "破晓猎人"
	return "见习猎人"

# Draft flag, 32 seed bits, 6 bits for the ordered starter and one for the destination.
# Only current normal hunts are shareable. No save files or account data.
static func encode(r):
	if r.is_empty() or r.day or r.get("pool")!=Book.NAMES.size() or not r.has("opening"): return ""
	var p=r.opening
	var order=slot(p,p[0]>p[1])
	# Preserve all 36 original IDs. Reserve the next twelve for cardless starts.
	var build=36+order if r.variant==Book.BARE else order*3+r.variant
	# IDs 48..63 are invalid in both legacy formats. They keep incomplete
	# extended codes from being accepted while the player is still typing.
	var encounters=0
	if r.get("shell",false): encounters|=SHELL
	if r.get("thief",false): encounters|=THIEF
	if r.get("valve",false): encounters|=VALVE
	var cave=r.get("cave",false)
	var reed=r.get("reed",false)
	var glint=r.get("glint",false)
	var brute=r.get("brute",false)
	var star=r.get("star",false)
	var wire=r.get("wire",false)
	var burrow=r.get("burrow",false)
	var coil=r.get("coil",false)
	var lamp=r.get("lamp",false)
	var glade=r.get("glade",false)
	var wisp=r.get("wisp",false)
	if not wisp is bool: return ""
	if not lamp is bool or not glade is bool or (glade and r.get("ferry",false)): return ""
	var flags=r.get("roads",0)
	if not flags is int or flags<0 or flags>7: return ""
	if not cave is bool or not brute is bool or (cave and (flags&1)): return ""
	if not reed is bool or not glint is bool or (reed and (cave or (flags&1))): return ""
	if not star is bool or not burrow is bool or (star and (flags&4)): return ""
	if not wire is bool or not coil is bool or (wire and (flags&2)): return ""
	var long_code=cave or brute or star
	var opening_code=lamp or glade or wisp or reed or glint
	var full_code=burrow or wire or coil or opening_code
	var prefix_build=(EXTENDED | (build&15)) if encounters or long_code or full_code else build
	var value=(int(r.get("weighted",false))<<39)|(r.seed<<7)|(prefix_build<<1)|int(r.get("queen",false))
	var raw=""
	var check=1
	for n in 8:
		var digit=(value>>((7-n)*5))&31
		raw+=LETTERS[digit]
		check=(check*3+digit)%32
	var prefix=raw.substr(0,4)+"-"+raw.substr(4)+"-"
	if r.get("bells",false): flags|=8
	if r.get("ferry",false): flags|=16
	if full_code:
		# Y and Z retain the guard rule. Starter groups 0..2 are the old
		# 13-character layout. Group 3 never formed a valid starter, so
		# it marks a 14-character code before the last digit is typed.
		var marker=COIL_GROUP if coil else BURROW_GROUP
		var starter=build>>4
		var routes=(3 if opening_code else starter)|(int(cave)<<2)|(int(star)<<3)|(int(wire)<<4)
		if glint:
			# At 12 characters, groups 21..24 specify a cave and reject
			# bit 16 in digit 11. Force that bit to reject every truncated
			# prefix, moving the wire choice alongside the guard instead.
			marker=GLINT_GROUP+int(coil)+2*int(wire)
			routes|=16
		if reed:
			# In digit 13, group 3 selects the reed bank. Its two unused
			# road bits (cave, bridge) store groups 0/1/2 as 00/10/11.
			if starter>=1: routes|=4
			if starter==2: flags|=1
			starter=3
		encounters|=(int(brute)<<3)|(int(not burrow)<<4)
		var payload=[marker,flags,routes,encounters]
		if opening_code:
			# Preserve both first-act encounter rules across reroutes.
			if glade: starter|=GLADE
			if not lamp: starter|=NO_LAMP
			if wisp: starter|=WISP
			payload.append(starter)
		for digit in payload:
			prefix+=LETTERS[digit]
			check=(check*3+digit)%32
		return prefix+LETTERS[check]
	if encounters or long_code:
		# 0..20 retain the 11-character codes. Groups 21..23 and 24..26
		# select the cave without and with the brute, 27..29 other roads.
		var group=(encounters-1)*3
		if cave: group=BRUTE_CAVE_GROUP if brute else CAVE_GROUP
		elif long_code: group=BRUTE_OTHER_GROUP
		var high=group+(build>>4)
		check=((check*3+high)*3+flags)%32
		prefix+=LETTERS[high]+LETTERS[flags]
		if long_code:
			# Older non-cave runs also need a long code after switching to
			# the steppe. Preserve their disabled brute on later reroutes.
			if star: encounters|=STAR
			if not cave and not brute: encounters|=NO_BRUTE
			prefix+=LETTERS[encounters]
			check=(check*3+encounters)%32
		return prefix+LETTERS[check]
	# Preserve 9/10-character codes for older runs, including all five flags.
	var suffix=LETTERS[(check+flags)%32] if flags else ""
	return prefix+suffix+LETTERS[(check+3*flags)%32]

static func clean(text):
	return text.to_upper().strip_edges().replace("-","").replace(" ","")

static func decode(text):
	var raw=clean(text)
	if raw.length()<9 or raw.length()>MAX_LENGTH: return {}
	var value=0
	var check=1
	for n in 8:
		var digit=LETTERS.find(raw[n])
		if digit<0: return {}
		value=(value<<5)|digit
		check=(check*3+digit)%32
	var build=(value>>1)&63
	var extended=raw.length()>=11
	var cave=false
	var reed=false
	var glint=false
	var brute=false
	var star=false
	var wire=false
	var burrow=false
	var coil=false
	var lamp=false
	var glade=false
	var wisp=false
	if extended!=(build>=EXTENDED): return {}
	var flags=0
	var encounters=0
	if raw.length()>=13:
		var marker=LETTERS.find(raw[8])
		flags=LETTERS.find(raw[9])
		var routes=LETTERS.find(raw[10])
		encounters=LETTERS.find(raw[11])
		if flags<0 or routes<0 or encounters<0: return {}
		if raw.length()==14 and marker>=GLINT_GROUP and marker<GLINT_GROUP+4:
			if not (routes&16): return {}
			glint=true
			coil=bool((marker-GLINT_GROUP)&1)
			wire=bool((marker-GLINT_GROUP)&2)
		else:
			if marker not in [BURROW_GROUP,COIL_GROUP]: return {}
			coil=marker==COIL_GROUP
			wire=bool(routes&16)
		var starter=routes&3
		if (raw.length()==14)!=(starter==3): return {}
		var payload=[marker,flags,routes,encounters]
		if starter==3:
			var opening=LETTERS.find(raw[12])
			if opening<0: return {}
			glade=bool(opening&GLADE)
			lamp=not (opening&NO_LAMP)
			wisp=bool(opening&WISP)
			starter=opening&3
			reed=starter==3
			if (glade and (flags&16)) or (not glade and not lamp and not wisp and not reed and not glint): return {}
			if reed:
				if (flags&1) and not (routes&4): return {}
				starter=int(bool(routes&4))+(flags&1)
				# The checksum uses the original payload. Consumers only
				# receive the logical roads, never the temporary bits.
				flags&=~1
				routes&=~4
			payload.append(opening)
		build=(starter<<4)|(build&15)
		cave=bool(routes&4)
		star=bool(routes&8)
		brute=bool(encounters&8)
		burrow=not (encounters&16)
		if raw.length()==13 and not burrow and not wire and not coil: return {}
		if (cave and (flags&1)) or (star and (flags&4)) or (wire and (flags&2)): return {}
		for digit in payload:
			check=(check*3+digit)%32
	elif extended:
		var high=LETTERS.find(raw[8])
		flags=LETTERS.find(raw[9])
		if high<0 or high>=BRUTE_OTHER_GROUP+3 or flags<0: return {}
		if (raw.length()==12)!=(high>=CAVE_GROUP): return {}
		build=((high%3)<<4)|(build&15)
		check=((check*3+high)*3+flags)%32
		if high>=CAVE_GROUP:
			cave=high<BRUTE_OTHER_GROUP
			brute=high>=BRUTE_CAVE_GROUP
			encounters=LETTERS.find(raw[10])
			if encounters<0: return {}
			star=bool(encounters&STAR)
			if (cave and (flags&1)) or (star and (flags&4)): return {}
			if encounters&NO_BRUTE:
				if cave or not star: return {}
				brute=false
			check=(check*3+encounters)%32
		else:
			encounters=1+int(high/3)
	elif raw.length()==10:
		var branch=LETTERS.find(raw[8])
		flags=posmod(branch-check,32)
		if branch<0 or flags==0: return {}
		check=(check+3*flags)%32
	if raw[-1]!=LETTERS[check]: return {}
	var order=build-36 if build>=36 else int(build/3)
	var p=PAIRS[int(order/2)].duplicate()
	if order%2: p.reverse()
	return {"roads":flags&7,"cave":cave,"star":star,"bells":bool(flags&8),"ferry":bool(flags&16),"weighted":bool(value>>39),
		"shell":bool(encounters&SHELL),"thief":bool(encounters&THIEF),"valve":bool(encounters&VALVE),"brute":brute,
		"burrow":burrow,"wire":wire,"coil":coil,"lamp":lamp,"glade":glade,"wisp":wisp,"reed":reed,"glint":glint,
		"seed":(value>>7)&0xffffffff,"pair":p,"variant":Book.BARE if build>=36 else build%3,"queen":bool(value&1)}
