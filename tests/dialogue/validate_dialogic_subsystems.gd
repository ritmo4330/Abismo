extends SceneTree


func _initialize() -> void:
	call_deferred("_verify")


func _verify() -> void:
	var dialogic := root.get_node("Dialogic")
	var active := 0
	for child: Node in dialogic.get_children():
		if child is DialogicSubsystem:
			active += 1
			if dialogic.get(child.name) != child:
				push_error("Wrong Dialogic accessor for %s" % child.name)
				quit(1)
				return

	# A generated getter that calls new() just to infer its type creates a
	# second, detached subsystem. Checking the accessor alone misses it.
	for id: int in Node.get_orphan_node_ids():
		var node := instance_from_id(id)
		if node is DialogicSubsystem:
			push_error("Detached Dialogic subsystem: %s" % node.get_script().resource_path)
			quit(1)
			return
	if active == 0:
		push_error("No Dialogic subsystems installed")
		quit(1)
		return
	print("PASS: %d Dialogic subsystems, each accessor returns its installed node" % active)
	quit(0)
