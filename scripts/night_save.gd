extends RefCounted

const VERSION=4
const FIELDS=["night_version","pair","hunt_seed","kills","hp","elapsed","hand","hero",
	"card_cd","other_card_cd","mask_cd","dash_cd","stats","mains","links","wind","returns",
	"ranks","owned","level","xp","loot"]

static func snapshot(g) -> Dictionary:
	var f=g.free_build
	var data={
		"night_version":VERSION,"crit_meter":f.crit_meter,"pair":g.pair.duplicate(),"hunt_seed":g.hunt_seed,
		"kills":g.kills,"hp":g.hp,"elapsed":g.elapsed,"hand":g.hand,"hero":g.hero,
		"owned":g.growth.owned.duplicate(true),"level":g.night.level,"xp":g.night.xp,
		"loot":g.night.loot.snapshot(),
		"recap":{"lead":g.starting_pair[0],"event":g.night.recap.event,"partial":g.night.recap.partial,
			"damage":[g.dealt[g.pair[0]],g.dealt[g.pair[1]]]}
	}
	for key in ["card_cd","other_card_cd","mask_cd","dash_cd"]:
		data[key]=maxf(0,g.get(key))
	for key in ["stats","mains","links","wind","returns","ranks"]:
		data[key]=f.get(key).duplicate()
	return data

static func _in_range(value,limit) -> bool:
	return (value is float or value is int) and is_finite(value) and value>=0 and value<=limit

static func _skills(g,s) -> bool:
	var rules=g.free_build.rules
	for key in ["pair","mains","links","wind","returns","ranks"]:
		if not g.RunSave._array(s[key],2): return false
	for i in 2:
		var rank=s.ranks[i]
		if not g.RunSave._integer(s.pair[i],0,g.MASKS.size()-1): return false
		if not g.RunSave._integer(rank,0,4): return false
		var main=s.mains[i]
		if not main is int or main not in rules.mains or (main==-1)!=(rank==0): return false
		if not s.links[i] is int: return false
		if rank<2:
			if s.links[i]!=-1: return false
		elif s.links[i] not in rules.links: return false
		if not g.RunSave._integer(s.wind[i],0,2): return false
		if (s.wind[i]>0)!=(rank>=3 and main==g.WIND): return false
		if not s.returns[i] is bool or s.returns[i]!=(rank>=3 and main==g.THROW): return false
	return s.pair[0]!=s.pair[1]

static func _growth(g,s) -> bool:
	# IDs 0 and 4 can predate the shape gate even on a migrated V3 save.
	# For newer forms, count only passives learned earlier on the same mask.
	var growth=g.growth
	var limit=int(growth.night_rules.path_limit)
	var cards=growth.rules.cards if s.night_version==1 else growth.night_rules.cards
	if not g.RunSave._growth_valid(s,(limit+1)*s.pair.size(),cards): return false
	for mask in s.pair:
		var shaped=false
		var learned=0
		for id in s.owned[mask]:
			if s.night_version==2 and id>7: return false
			if not growth.is_shape(id):
				learned+=1
				continue
			if shaped: return false
			shaped=true
			if id!=growth.WIDE and id!=growth.FOCUSED:
				if learned<growth.night_rules.shape_upgrades or s.level<growth.night_rules.shape_level: return false
		if learned>(limit if s.night_version>=3 else 3): return false
	return true

static func _recap_valid(g,s) -> bool:
	var record=s.get("recap")
	if not record is Dictionary or record.size()!=4: return false
	if not record.has_all(["lead","damage","event","partial"]): return false
	if not record.lead is int or record.lead not in s.pair or not record.partial is bool: return false
	if not g.night.recap.valid(record.event) or not g.RunSave._array(record.damage,2): return false
	for value in record.damage:
		if not _in_range(value,1.0e12): return false
	return true

static func valid(g,s) -> bool:
	if not s is Dictionary or not s.has_all(FIELDS): return false
	if not g.RunSave._integer(s.night_version,1,VERSION): return false
	var legacy=s.night_version==1
	if s.size()!=FIELDS.size()+int(not legacy)+int(s.night_version>=4): return false
	if not legacy and not g.RunSave._integer(s.get("crit_meter"),0,99): return false
	if not g.RunSave._integer(s.hunt_seed,0,4294967295) or not g.RunSave._integer(s.kills,0,1000000): return false
	if not g.RunSave._integer(s.hp,1,8) or not g.RunSave._integer(s.hand,0,1): return false
	var night=g.night
	# Autosave waits until all pending picks are resolved. It may occur just
	# after a minute boundary, but never after the last tick of a run.
	if not _in_range(s.elapsed,night.rules.duration) or s.elapsed>=night.rules.duration: return false
	if not s.hero is Vector2 or not s.hero.is_finite() or s.hero!=g.bound(s.hero): return false
	if not _in_range(s.mask_cd,g.MaskPass.rules.switch_seconds) or not _in_range(s.dash_cd,g.hunter.dash_cooldown): return false
	for key in ["card_cd","other_card_cd"]:
		if not _in_range(s[key],g.hunter.cast_cooldowns[1]): return false
	if not g.RunSave._integer(s.level,1,1000) or not g.RunSave._integer(s.xp,0,night.need(s.level)-1): return false
	if not _skills(g,s) or not _growth(g,s): return false
	if s.night_version>=4 and not _recap_valid(g,s): return false
	var count=g.free_build.rules.night_stats.size()
	if s.night_version<3: count=4 if legacy else 8
	if not g.RunSave._array(s.stats,count): return false
	var left=s.level-1
	for amount in s.stats:
		if not g.RunSave._integer(amount,0,left): return false
		left-=amount
	if left!=0 or not night.loot.valid(s.loot): return false
	if s.loot.totals[0]<=s.kills: return true
	# A single scheduled mouse can pay a bounded bonus on top of its kill.
	var mouse=night.creatures.by_id.mouse
	return s.night_version>=4 and s.kills>0 and s.elapsed>=mouse.start and s.loot.totals[0]<=s.kills+int(mouse.bonus)
