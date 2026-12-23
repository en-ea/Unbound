class_name Foes
## Everyone a blow or a power can hurt: the creatures and bandits (group "enemy") and the grown people of
## the lands (world/npc.gd). Aiming, the lock and the music still go by "enemy" alone.


static func all(tree: SceneTree) -> Array[Node]:
	var out := tree.get_nodes_in_group("enemy")
	for n in tree.get_nodes_in_group("npc_body"):
		if n.is_alive():
			out.append(n)
	return out
