class_name ToolSystem
extends RefCounted
## Owns the currently equipped axe tier and handles upgrades.

signal tool_changed(tool: ToolDefinition)

var tier: int = 0
var _catalog: ContentCatalog


func _init(catalog: ContentCatalog) -> void:
	_catalog = catalog


func current() -> ToolDefinition:
	return _catalog.get_tool_by_tier(tier)


func next_tool() -> ToolDefinition:
	return _catalog.get_tool_by_tier(tier + 1)


func damage() -> float:
	var t := current()
	return t.damage if t else 1.0


func can_upgrade(ledger: ResourceLedger, player_level: int) -> bool:
	var nxt := next_tool()
	return nxt != null and player_level >= nxt.required_level and ledger.can_afford(ResourceIds.COINS, nxt.price)


## Buys the next tier. Atomic: either coins are spent and the tier rises, or nothing changes.
func upgrade(ledger: ResourceLedger, player_level: int) -> bool:
	if not can_upgrade(ledger, player_level):
		return false
	var nxt := next_tool()
	if not ledger.spend(ResourceIds.COINS, nxt.price):
		return false
	tier = nxt.tier
	tool_changed.emit(nxt)
	return true


func to_dict() -> Dictionary:
	return {"tier": tier}


func from_dict(data: Dictionary) -> void:
	tier = clampi(int(data.get("tier", 0)), 0, _catalog.max_tool_tier())
