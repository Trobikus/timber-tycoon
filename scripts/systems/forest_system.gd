class_name ForestSystem
extends RefCounted
## Simulation of one forest area: tree slots, damage, felling and regrowth.
##
## All slots are advanced by a single [method tick] call from the game loop,
## never by per-tree processes. Ticking is deterministic: tick(a) + tick(b)
## produces the same state as tick(a + b).

signal tree_damaged(slot: TreeSlot, damage: float)
signal tree_felled(slot: TreeSlot, species: TreeSpecies)
signal tree_regrown(slot: TreeSlot)
signal tree_sprouted(slot: TreeSlot)

## Fraction of regrowth after which a sapling becomes visible.
const SPROUT_THRESHOLD := 0.35

var slots: Array[TreeSlot] = []
var _catalog: ContentCatalog
var _rng := RandomNumberGenerator.new()


func _init(catalog: ContentCatalog, slot_count: int = 0, seed_value: int = 1337) -> void:
	_catalog = catalog
	_rng.seed = seed_value
	for i in slot_count:
		var slot := TreeSlot.new()
		slot.index = i
		slot.visual_seed = _rng.randi()
		_plant(slot, _pick_species(1))
		slots.append(slot)


func get_slot(index: int) -> TreeSlot:
	if index < 0 or index >= slots.size():
		return null
	return slots[index]


func species_of(slot: TreeSlot) -> TreeSpecies:
	return _catalog.get_species(slot.species_id)


## Applies damage to a standing tree. Returns the felled species or null.
func damage_tree(index: int, amount: float) -> TreeSpecies:
	var slot := get_slot(index)
	if slot == null or not slot.is_standing() or amount <= 0.0:
		return null
	slot.hp = maxf(0.0, slot.hp - amount)
	tree_damaged.emit(slot, amount)
	if slot.hp > 0.0:
		return null
	var species := species_of(slot)
	slot.state = TreeSlot.State.FELLED
	slot.regrow_total = species.regrow_seconds if species else 10.0
	slot.regrow_remaining = slot.regrow_total
	tree_felled.emit(slot, species)
	return species


## Advances regrowth of all felled trees by `delta` seconds.
## `player_level` controls which species may grow back.
func tick(delta: float, player_level: int = 1) -> void:
	if delta <= 0.0:
		return
	for slot in slots:
		if slot.is_standing():
			continue
		var before := slot.regrow_progress()
		slot.regrow_remaining = maxf(0.0, slot.regrow_remaining - delta)
		var after := slot.regrow_progress()
		if before < SPROUT_THRESHOLD and after >= SPROUT_THRESHOLD and slot.regrow_remaining > 0.0:
			tree_sprouted.emit(slot)
		if slot.regrow_remaining <= 0.0:
			_regrow(slot, player_level)


func standing_count() -> int:
	var n := 0
	for slot in slots:
		if slot.is_standing():
			n += 1
	return n


func _regrow(slot: TreeSlot, player_level: int) -> void:
	# The new species is chosen from a per-slot deterministic stream so offline
	# catch-up and live play pick identical trees.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([slot.visual_seed, slot.index])
	slot.visual_seed = rng.randi()
	_plant(slot, _pick_species(player_level, rng))
	tree_regrown.emit(slot)


func _plant(slot: TreeSlot, species: TreeSpecies) -> void:
	slot.species_id = species.id if species else &""
	slot.max_hp = species.max_hp if species else 1.0
	slot.hp = slot.max_hp
	slot.state = TreeSlot.State.STANDING
	slot.regrow_remaining = 0.0


func _pick_species(player_level: int, rng: RandomNumberGenerator = null) -> TreeSpecies:
	if rng == null:
		rng = _rng
	var pool: Array[TreeSpecies] = []
	var total := 0.0
	for s in _catalog.species:
		if s.unlock_level <= player_level and s.spawn_weight > 0.0:
			pool.append(s)
			total += s.spawn_weight
	if pool.is_empty():
		return null
	var roll := rng.randf() * total
	for s in pool:
		roll -= s.spawn_weight
		if roll <= 0.0:
			return s
	return pool.back()


func to_dict() -> Dictionary:
	var arr := []
	for slot in slots:
		arr.append(slot.to_dict())
	return {"slots": arr}


func from_dict(data: Dictionary) -> void:
	var arr: Array = data.get("slots", [])
	for i in mini(arr.size(), slots.size()):
		if typeof(arr[i]) != TYPE_DICTIONARY:
			continue
		var slot := slots[i]
		slot.from_dict(arr[i])
		var species := species_of(slot)
		if species == null:
			# Unknown species (removed content): replant safely.
			_plant(slot, _pick_species(1))
		else:
			slot.max_hp = species.max_hp
			slot.hp = clampf(slot.hp, 0.0, slot.max_hp)
			if slot.is_standing() and slot.hp <= 0.0:
				slot.hp = slot.max_hp
