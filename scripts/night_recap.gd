extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_recap.json"))
var partial=false
var event=""

func reset():
	partial=false
	event=""

func valid(id) -> bool:
	return id is String and (id.is_empty() or rules.events.has(id))

# Keep the first real outcome at each priority. Preview labels, missed
# attacks and practice rooms never enter this single checkpoint field.
func record(g,id):
	if not g.night.active or id==event: return
	if event.is_empty() or rules.events[id].priority>rules.events[event].priority:
		event=id

func highlight(_g) -> String:
	return "" if event.is_empty() else rules.events[event].text

func tip(g) -> String:
	# If the player has already pulled off the weapon reaction, point at
	# their pair's charged dash instead of explaining the same move again.
	if event in ["shatter","grass_shatter","grass_ember","carry","relay","storm"]:
		return rules.dash_tip%[g.bond.rules.interval,g.bond.combo(g).tip]
	var key="%d%d"%g.starting_pair
	return rules.tips[key]
