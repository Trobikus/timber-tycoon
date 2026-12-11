class_name ResourceIds
extends RefCounted
## Canonical identifiers for every tracked resource.
## Using StringName constants avoids typos and keeps save keys stable.

const WOOD: StringName = &"wood"
const COINS: StringName = &"coins"
const XP: StringName = &"xp"
const SAPLINGS: StringName = &"saplings"
const RESEARCH: StringName = &"research"
const PRESTIGE: StringName = &"prestige"

const ALL: Array[StringName] = [WOOD, COINS, XP, SAPLINGS, RESEARCH, PRESTIGE]
