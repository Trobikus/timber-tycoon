extends SceneTree
## Prints the balancing report for the first 15 minutes (Markdown).
## Run: godot --headless --path . -s res://tools/balance_report.gd -- --no-save [--seconds=900] [--seed=1337]

func _init() -> void:
	var seconds := 900.0
	var seed_value := 1337
	var strategy := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="):
			seconds = float(arg.trim_prefix("--seconds="))
		elif arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
		elif arg == "--cheapest":
			strategy = 0
	var sim = load("res://scripts/economy/balance_simulator.gd").new(load("res://resources/catalog.tres"), seed_value, strategy)
	var m: Dictionary = sim.run(seconds)
	print(sim.report(m))
	quit()
