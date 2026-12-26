extends RefCounted

# Each row uses the mask ID. Column zero is the unmodified weapon.
static var profiles=JSON.parse_string(FileAccess.get_file_as_string("res://data/weapons.json"))
static var openers=JSON.parse_string(FileAccess.get_file_as_string("res://data/openers.json"))
static var styles=["","环","贯"]
static var enhanced={}

static func matches(mask,form,style):
	return form>0 and styles[form]==style and openers[mask].has(style)

static func boosted(mask,form):
	var key=mask*3+form
	if not enhanced.has(key):
		var result=profiles[mask][form].duplicate()
		result.merge(openers[mask][styles[form]],true)
		if result.get("radial",false) and result.has("spread"):
			result.spread=TAU/result.count
		enhanced[key]=result
	return enhanced[key]

static func valid(forms,pair):
	if not forms is Array or forms.size()!=4: return false
	for i in 4:
		if not forms[i] is int or forms[i]<0 or forms[i]>2: return false
		if forms[i] and i not in pair: return false
	return true

static func recovered(data):
	if data.has("forms"): return data.forms.duplicate()
	var forms=[0,0,0,0]
	# Older mid-run saves missed the forge. Grant the default for completed choices.
	for i in 2:
		var unlock=1+2*i
		if data.wave>unlock or (data.wave==unlock and data.mode!="reward"):
			forms[data.starting_pair[i]]=1
	return forms

static func beam_path(enemies,origin,first,reach,profile):
	var axis=origin.direction_to(first.p)
	if axis==Vector2.ZERO: axis=Vector2.RIGHT
	var finish=origin+axis*reach
	var others=[]
	for e in enemies:
		if e.hp<=0 or is_same(e,first): continue
		if (e.p-origin).dot(axis)<0 or origin.distance_to(e.p)>=reach: continue
		var closest=Geometry2D.get_closest_point_to_segment(e.p,origin,finish)
		if closest.distance_to(e.p)<e.r+profile.width: others.append(e)
	others.sort_custom(func(a,b): return origin.distance_squared_to(a.p)<origin.distance_squared_to(b.p))
	var hits=[first]+others.slice(0,int(profile.count)-1)
	if hits.size()==profile.count:
		var length=0.0
		for e in hits: length=maxf(length,(e.p-origin).dot(axis))
		finish=origin+axis*length
	return {"end":finish,"hits":hits}
