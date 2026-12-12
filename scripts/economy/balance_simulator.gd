class_name BalanceSimulator
extends RefCounted
## Reproducible balancing model of an active player.
##
## Drives a real GameState with the same timings the presentation uses
## (swing duration, walking speed, slot spacing) and a simple, explainable
## player strategy: always chop the nearest standing tree, sell after every
## felled tree and immediately buy the cheapest affordable improvement.
## Deterministic for a given seed, so balancing changes can be compared.

## Horizontal distance between forest slots in the scene (px).
const SLOT_SPACING := 215.0
## Distance from the cabin to the first slot, in slots.
const HOME_OFFSET := 1.0
## Human reaction / aiming time per tree (s).
const CLICK_OVERHEAD := 0.4

enum Strategy { CHEAPEST_FIRST, BEST_VALUE }

## How much each upgrade effect contributes to income in this model.
## Walking is only a small share of the time per tree, so it is weighted low.
const EFFECT_WEIGHT := {
	UpgradeDefinition.Effect.DAMAGE: 1.0,
	UpgradeDefinition.Effect.SWING_SPEED: 0.9,
	UpgradeDefinition.Effect.WOOD_PRICE: 1.0,
	UpgradeDefinition.Effect.REGROWTH: 0.6,
	UpgradeDefinition.Effect.MOVE_SPEED: 0.3,
}

var strategy: Strategy = Strategy.BEST_VALUE
var state: GameState
var time := 0.0
var idle_time := 0.0
var events: Array[Dictionary] = []  # {time, kind, label}

var _pos := -HOME_OFFSET


func _init(catalog: ContentCatalog, seed_value: int = 1337, player_strategy: Strategy = Strategy.BEST_VALUE) -> void:
	strategy = player_strategy
	state = GameState.new(catalog, seed_value)
	state.progression.leveled_up.connect(func(l): _event(&"level", "Level %d" % l))
	state.purchase_succeeded.connect(_on_purchase)


func run(duration: float) -> Dictionary:
	while time < duration:
		var target := _nearest_standing()
		if target == -1:
			_advance(0.25)
			idle_time += 0.25
			continue
		var dist := absf(target - _pos) * SLOT_SPACING
		if dist > 0.0:
			_advance(maxf(dist / state.move_speed(), 0.12))
		_pos = target
		_advance(CLICK_OVERHEAD)
		var slot := state.forest.get_slot(target)
		while slot.is_standing() and time < duration:
			_advance(state.swing_seconds())
			state.chop(target)
		state.sell_all_wood()
		if strategy == Strategy.CHEAPEST_FIRST:
			_buy_everything_affordable()
		else:
			_buy_best_value()
	return metrics(duration)


func metrics(duration: float) -> Dictionary:
	var purchases := events.filter(func(e): return e.kind == &"purchase")
	var moments := events.filter(func(e): return e.kind == &"purchase" or e.kind == &"level")
	var max_gap := 0.0
	var last := 0.0
	for e in moments:
		max_gap = maxf(max_gap, e.time - last)
		last = e.time
	max_gap = maxf(max_gap, duration - last)
	var per_upgrade := {}
	for def in state.upgrades.definitions():
		per_upgrade[def.id] = state.upgrades.level_of(def.id)
	return {
		"duration": duration,
		"first_purchase": purchases[0].time if not purchases.is_empty() else INF,
		"purchases": purchases.size(),
		"max_progress_gap": max_gap,
		"idle_ratio": idle_time / maxf(duration, 0.001),
		"level": state.progression.level,
		"tool_tier": state.tools.tier,
		"upgrades": per_upgrade,
		"lifetime_coins": state.ledger.get_lifetime(ResourceIds.COINS),
		"lifetime_wood": state.ledger.get_lifetime(ResourceIds.WOOD),
		"trees_felled": state.trees_felled,
		"coins_left": state.ledger.get_amount(ResourceIds.COINS),
	}


## Cheapest affordable option first (tool tier or any upgrade).
func _buy_everything_affordable() -> void:
	while true:
		var best_cost := INF
		var best_id: StringName = &""
		if state.check_tool_upgrade() == Purchase.Result.OK:
			best_cost = state.tools.next_tool().price
			best_id = &"__tool"
		for def in state.upgrades.definitions():
			if state.upgrades.check(def.id, state.ledger, state.progression.level) == Purchase.Result.OK:
				var c := state.upgrades.next_cost(def.id)
				if c < best_cost:
					best_cost = c
					best_id = def.id
		if best_id == &"":
			return
		if best_id == &"__tool":
			state.upgrade_tool()
		else:
			state.buy_upgrade(best_id)


## Greedy "income gain per coin": buys the best-scoring option. If it is not
## affordable yet, the player still buys an affordable option that is at least
## half as good, otherwise saves up (a typical deliberate player).
func _buy_best_value() -> void:
	while true:
		var options: Array = []  # [score, id, cost]
		var nxt := state.tools.next_tool()
		if nxt and state.progression.level >= nxt.required_level:
			options.append([(nxt.damage / maxf(state.tools.damage(), 0.001) - 1.0) / nxt.price, &"__tool", nxt.price])
		for def in state.upgrades.definitions():
			var lvl := state.upgrades.level_of(def.id)
			if state.upgrades.is_maxed(def.id) or state.progression.level < def.required_level_for(lvl):
				continue
			var ratio := def.multiplier_at(lvl + 1) / def.multiplier_at(lvl) - 1.0
			var cost := state.upgrades.next_cost(def.id)
			options.append([ratio * EFFECT_WEIGHT.get(def.effect, 1.0) / cost, def.id, cost])
		if options.is_empty():
			return
		options.sort_custom(func(a, b): return a[0] > b[0])
		var best_score: float = options[0][0]
		var choice: StringName = &""
		for o in options:
			if o[0] < best_score * 0.5:
				break
			if state.ledger.can_afford(ResourceIds.COINS, o[2]):
				choice = o[1]
				break
		if choice == &"":
			return
		if choice == &"__tool":
			state.upgrade_tool()
		else:
			state.buy_upgrade(choice)


func _nearest_standing() -> int:
	var best := -1
	var best_d := INF
	for slot in state.forest.slots:
		if slot.is_standing():
			var d := absf(slot.index - _pos)
			if d < best_d:
				best_d = d
				best = slot.index
	return best


func _advance(dt: float) -> void:
	state.simulate(dt)
	time += dt


func _on_purchase(kind: StringName, id: StringName) -> void:
	var label := ""
	if kind == &"tool":
		label = state.tools.current().display_name
	else:
		var def := state.upgrades.get_def(id)
		label = "%s %d" % [def.display_name, state.upgrades.level_of(id)]
	_event(&"purchase", label)


func _event(kind: StringName, label: String) -> void:
	events.append({"time": time, "kind": kind, "label": label})


## Markdown summary used by tools/balance_report.gd and docs/BALANCING.md.
func report(m: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("| Kennzahl | Wert |")
	lines.append("|---|---|")
	lines.append("| Simulierte Zeit | %d s |" % int(m.duration))
	lines.append("| Erster Kauf | %.0f s |" % m.first_purchase)
	lines.append("| Käufe | %d |" % m.purchases)
	lines.append("| Längste Pause ohne Fortschrittsmoment | %.0f s |" % m.max_progress_gap)
	lines.append("| Leerlauf (kein Baum verfügbar) | %.1f %% |" % (m.idle_ratio * 100.0))
	lines.append("| Level | %d |" % m.level)
	lines.append("| Axt-Stufe | %d |" % m.tool_tier)
	lines.append("| Gefällte Bäume | %d |" % m.trees_felled)
	lines.append("| Verdiente Münzen | %s |" % EconomyMath.format_number(m.lifetime_coins))
	for id in m.upgrades:
		lines.append("| Upgrade %s | Stufe %d |" % [state.upgrades.get_def(id).display_name, m.upgrades[id]])
	lines.append("")
	lines.append("| Zeit | Ereignis |")
	lines.append("|---|---|")
	for e in events:
		lines.append("| %d:%02d | %s%s |" % [int(e.time) / 60, int(e.time) % 60, "⭐ " if e.kind == &"level" else "", e.label])
	return "\n".join(lines)
