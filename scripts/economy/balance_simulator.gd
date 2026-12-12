class_name BalanceSimulator
extends RefCounted
## Reproducible balancing model of an active player.
##
## Drives a real GameState with the same timings the presentation uses
## (swing duration, walking speed, slot spacing) and a simple, explainable
## player strategy: always chop the nearest standing tree, sell after every
## felled tree and buy improvements (tools, upgrades, workers) by a fixed rule.
## Worker production runs through GameState.simulate exactly as in the game.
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
## Value of automation the active model cannot measure directly (the model sells
## by hand after every tree and never goes offline): carriers and offline
## upgrades are valued as this share of the passive income they secure.
const COMFORT_WEIGHT := 0.35
## Window for the estimate of the player's own (active) income.
const ACTIVE_WINDOW := 60.0

var strategy: Strategy = Strategy.BEST_VALUE
var state: GameState
var time := 0.0
var idle_time := 0.0
var events: Array[Dictionary] = []  # {time, kind, label}

var _pos := -HOME_OFFSET
var _chops: Array = []  # [time, wood] of trees felled by the player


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
		var species := state.forest.species_of(slot)
		while slot.is_standing() and time < duration:
			_advance(state.swing_seconds())
			state.chop(target)
		if not slot.is_standing() and species:
			_chops.append([time, species.wood_yield])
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
	var per_worker := {}
	for def in state.workers.definitions():
		per_worker[def.id] = state.workers.count_of(def.id)
	var rates := state.worker_rates()
	var active := _active_wood_rate()
	var passive_share: float = rates.wood / maxf(rates.wood + active, 0.000001)
	return {
		"duration": duration,
		"first_purchase": purchases[0].time if not purchases.is_empty() else INF,
		"purchases": purchases.size(),
		"max_progress_gap": max_gap,
		"idle_ratio": idle_time / maxf(duration, 0.001),
		"level": state.progression.level,
		"tool_tier": state.tools.tier,
		"upgrades": per_upgrade,
		"workers": per_worker,
		"passive_wood_per_s": rates.wood,
		"passive_share": passive_share,
		"wood_hauled": state.wood_hauled,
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
		for def in state.workers.definitions():
			var q := state.workers.quote(def.id, 1, state.ledger.get_amount(ResourceIds.COINS), state.progression.level)
			if q.result == Purchase.Result.OK and q.cost < best_cost:
				best_cost = q.cost
				best_id = StringName("__worker:" + String(def.id))
		if best_id == &"":
			return
		_execute(best_id)


## Greedy "income gain per coin": every option is scored by the estimated
## extra coins per second divided by its price. If the best option is not
## affordable yet, the player still buys an affordable option that is at least
## half as good, otherwise saves up (a typical deliberate player).
func _buy_best_value() -> void:
	while true:
		var options := _options()
		if options.is_empty():
			return
		options.sort_custom(func(a, b): return a[0] > b[0])
		var best_score: float = options[0][0]
		if best_score <= 0.0:
			return
		var choice: StringName = &""
		for o in options:
			if o[0] < best_score * 0.5:
				break
			if state.ledger.can_afford(ResourceIds.COINS, o[2]):
				choice = o[1]
				break
		if choice == &"":
			return
		_execute(choice)


## [score, id, cost] for every option the player may currently buy.
func _options() -> Array:
	var price := state.wood_price()
	var active := _active_wood_rate() * price
	var rates := state.worker_rates()
	var passive: float = rates.wood * price
	var options: Array = []
	var nxt := state.tools.next_tool()
	if nxt and state.progression.level >= nxt.required_level:
		var gain := active * (nxt.damage / maxf(state.tools.damage(), 0.001) - 1.0)
		options.append([gain / nxt.price, &"__tool", nxt.price])
	for def in state.upgrades.definitions():
		var lvl := state.upgrades.level_of(def.id)
		if state.upgrades.is_maxed(def.id) or state.progression.level < def.required_level_for(lvl):
			continue
		var ratio := def.multiplier_at(lvl + 1) / def.multiplier_at(lvl) - 1.0
		var gain := 0.0
		match def.effect:
			UpgradeDefinition.Effect.WOOD_PRICE:
				gain = (active + passive) * ratio
			UpgradeDefinition.Effect.WORKER_OUTPUT:
				gain = _bottleneck_gain(rates.fell * ratio, rates.fell, rates.supply) * price
			UpgradeDefinition.Effect.FORESTRY:
				gain = _bottleneck_gain(rates.supply * ratio, rates.supply, rates.fell) * price
			UpgradeDefinition.Effect.HAULING:
				gain = (minf(rates.sell * (1.0 + ratio), rates.wood) - minf(rates.sell, rates.wood)) * price * COMFORT_WEIGHT
			UpgradeDefinition.Effect.OFFLINE:
				gain = passive * ratio * state.offline_factor() * COMFORT_WEIGHT
			_:
				gain = active * ratio * EFFECT_WEIGHT.get(def.effect, 1.0)
		var cost := state.upgrades.next_cost(def.id)
		options.append([gain / cost, def.id, cost])
	for def in state.workers.definitions():
		var q := state.workers.quote(def.id, 1, INF, state.progression.level)
		if q.result != Purchase.Result.OK:
			continue
		var gain := 0.0
		match def.role:
			WorkerDefinition.Role.CUTTER:
				var add := def.rate * state.upgrades.multiplier(UpgradeDefinition.Effect.WORKER_OUTPUT)
				gain = _bottleneck_gain(add, rates.fell, rates.supply) * price
			WorkerDefinition.Role.FORESTER:
				var add := def.rate * state.upgrades.multiplier(UpgradeDefinition.Effect.FORESTRY)
				gain = _bottleneck_gain(add, rates.supply, rates.fell) * price
			WorkerDefinition.Role.CARRIER:
				var add := def.rate * state.upgrades.multiplier(UpgradeDefinition.Effect.HAULING)
				gain = (minf(rates.sell + add, rates.wood) - minf(rates.sell, rates.wood)) * price * COMFORT_WEIGHT
		options.append([gain / q.cost, StringName("__worker:" + String(def.id)), q.cost])
	return options


## Extra wood/s from raising `side` by `add` when output is min(side, other).
## If the other side is the bottleneck, the purchase only pays off together
## with a partner purchase, so it is valued at half its raw effect – otherwise
## a greedy player deadlocks when felling and regrowth are exactly balanced.
func _bottleneck_gain(add: float, side: float, other: float) -> float:
	var direct := minf(side + add, other) - minf(side, other)
	if direct > 0.000001:
		return direct
	return add * 0.5


func _execute(choice: StringName) -> void:
	if choice == &"__tool":
		state.upgrade_tool()
	elif String(choice).begins_with("__worker:"):
		state.hire_worker(StringName(String(choice).trim_prefix("__worker:")))
	else:
		state.buy_upgrade(choice)


## Wood per second the player fells by hand (average over ACTIVE_WINDOW).
func _active_wood_rate() -> float:
	var from := time - ACTIVE_WINDOW
	var wood := 0.0
	for i in range(_chops.size() - 1, -1, -1):
		if _chops[i][0] < from:
			break
		wood += _chops[i][1]
	return wood / clampf(time, 1.0, ACTIVE_WINDOW)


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
	elif kind == &"worker":
		label = "%s (%d)" % [state.workers.get_def(id).display_name, state.workers.count_of(id)]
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
	lines.append("| Passive Holzproduktion | %.2f Holz/s (%.0f %% des Holzes) |" % [m.passive_wood_per_s, m.passive_share * 100.0])
	for id in m.upgrades:
		lines.append("| Upgrade %s | Stufe %d |" % [state.upgrades.get_def(id).display_name, m.upgrades[id]])
	for id in m.workers:
		lines.append("| Arbeiter %s | %d |" % [state.workers.get_def(id).display_name, m.workers[id]])
	lines.append("")
	lines.append("| Zeit | Ereignis |")
	lines.append("|---|---|")
	for e in events:
		lines.append("| %d:%02d | %s%s |" % [int(e.time) / 60, int(e.time) % 60, "⭐ " if e.kind == &"level" else "", e.label])
	return "\n".join(lines)
