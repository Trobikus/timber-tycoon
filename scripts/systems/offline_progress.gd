class_name OfflineProgress
extends RefCounted
## Deterministic catch-up for time spent away from the game.
##
## Offline time is simulated with the same `GameState.simulate` code path as
## live play, in fixed-size steps, so results are identical regardless of
## frame rate or of how the away-time is split. Clock manipulation backwards
## yields nothing; very long absences are capped.

const MAX_OFFLINE_SECONDS := 8.0 * 3600.0
const STEP_SECONDS := 1.0


## Seconds that will actually be simulated for a given wall-clock gap.
static func effective_seconds(last_unix: float, now_unix: float, cap: float = MAX_OFFLINE_SECONDS) -> float:
	if last_unix <= 0.0 or now_unix <= last_unix:
		return 0.0
	return minf(now_unix - last_unix, cap)


## Applies offline progress to `state`. Returns a summary for the welcome-back UI.
static func apply(state: GameState, now_unix: float, cap: float = MAX_OFFLINE_SECONDS) -> Dictionary:
	var seconds := effective_seconds(state.last_tick_unix, now_unix, cap)
	var before := {}
	for id in ResourceIds.ALL:
		before[id] = state.ledger.get_amount(id)
	var remaining := seconds
	while remaining > 0.0:
		var step := minf(STEP_SECONDS, remaining)
		state.simulate(step)
		remaining -= step
	state.last_tick_unix = now_unix if now_unix > state.last_tick_unix else state.last_tick_unix
	var gains := {}
	for id in ResourceIds.ALL:
		var diff: float = state.ledger.get_amount(id) - before[id]
		if diff > 0.0:
			gains[id] = diff
	return {"seconds": seconds, "gains": gains}
