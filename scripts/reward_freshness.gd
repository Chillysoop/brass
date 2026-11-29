extends RefCounted

# A preference over an already eligible class/rarity pool. It never introduces
# a tile, changes a rarity, consumes randomness, or edits a saved draft.
# Fixed signature, authored milestone and copy offers are selected by callers
# before this helper sees the ordinary random roll.


static func family(id: String, tiles: Dictionary) -> String:
	return str(tiles.get(id, {}).get("family", id))


static func families(ids: Array, tiles: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for id: Variant in ids:
		if not id is String:
			continue
		var root := family(id, tiles)
		if root not in result:
			result.append(root)
	return result


static func prefer(pool: Array, tiles: Dictionary, recent: Array = [], selected: Array = [],
		owned: Array = [], minimum := 1) -> Array:
	if pool.is_empty():
		return []
	var held := families(owned, tiles)
	var other_roots := pool.filter(func(id: String): return not same_grade_family(id, selected, tiles))
	var fresh := other_roots.filter(func(id: String):
		var root := family(id, tiles)
		return not same_grade_family(id, recent, tiles) or root in held)
	# A requested pair of shop slots must not silently turn into a singleton.
	if fresh.size() >= minimum:
		return fresh
	if other_roots.size() >= minimum:
		return other_roots
	return pool.duplicate()


static func same_grade_family(id: String, others: Array, tiles: Dictionary) -> bool:
	var root := family(id, tiles)
	var rarity: String = tiles.get(id, {}).get("rarity", "common")
	return others.any(func(other: Variant): return other is String and family(other, tiles) == root \
		and tiles.get(other, {}).get("rarity", "common") == rarity)


static func replacement_pool(original: String, pool: Array, tiles: Dictionary, recent: Array = [],
		selected: Array = [], owned: Array = []) -> Array:
	var rarity: String = tiles.get(original, {}).get("rarity", "common")
	var same_tier := pool.filter(func(id: String): return tiles.get(id, {}).get("rarity", "common") == rarity)
	var eligible := prefer(same_tier, tiles, recent, selected, owned)
	# Leave an already fresh candidate alone. Mixed-tier shop decks first make
	# their original rarity roll, then improve only its eligible alternatives.
	return [original] if original in eligible else eligible


static func owned_ids(rows: Array) -> Array:
	var result: Array = []
	for row: Variant in rows:
		if not row is Array:
			continue
		for item: Variant in row:
			if item is Dictionary and item.get("id") is String:
				result.append(item.id)
	return result


static func history(record: Dictionary, key: String, owner := "") -> Array:
	var value: Variant = record.get(key, [] if owner.is_empty() else {})
	if not owner.is_empty():
		if not value is Dictionary:
			return []
		value = value.get(owner, [])
	if not value is Array:
		return []
	# Only one displayed three-card draft or one shop inventory is remembered.
	return value.slice(0, 8).filter(func(id: Variant): return id is String)
