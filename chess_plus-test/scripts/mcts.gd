class_name MCTS

extends RefCounted

 

## Monte Carlo Tree Search implementation

## This is the brain of the AI - it simulates thousands of games to find the best move

 

var root: MCTSNode = null

var max_iterations: int = 1000  # Number of simulations to run

var max_time_ms: float = 2000.0  # Maximum thinking time in milliseconds

var exploration_constant: float = 1.414  # sqrt(2) for UCB1

 

 

func _init(iterations: int = 1000, time_limit_ms: float = 2000.0):

	max_iterations = iterations

	max_time_ms = time_limit_ms

 

 

## Find the best move for the current game state

func search(game_state: GameState) -> Dictionary:

	root = MCTSNode.new(game_state)

 

	var start_time = Time.get_ticks_msec()

	var iterations_done = 0

 

	# Run simulations until time limit or iteration limit

	while iterations_done < max_iterations:

		var elapsed = Time.get_ticks_msec() - start_time

		if elapsed >= max_time_ms:

			break

 

		_run_iteration()

		iterations_done += 1

 

	# Debug output

	print("MCTS completed %d iterations in %.2f ms" % [iterations_done, Time.get_ticks_msec() - start_time])

	print("Root node visits: %d" % root.visits)

 

	# Get the best move

	var best_child = root.get_most_visited_child()

 

	if best_child:

		print("Best move: (%d,%d)->(%d,%d) with %d visits and %.2f%% win rate" % [

			best_child.move["from"].x,

			best_child.move["from"].y,

			best_child.move["to"].x,

			best_child.move["to"].y,

			best_child.visits,

			(best_child.wins / best_child.visits * 100.0) if best_child.visits > 0 else 0.0

		])

		return best_child.move

	else:

		print("ERROR: No best move found!")

		return {}

 

 

## Run one iteration of MCTS (Selection -> Expansion -> Simulation -> Backpropagation)

func _run_iteration() -> void:

	# 1. SELECTION: Start from root and select nodes until we reach a leaf

	var node = _select(root)

 

	# 2. EXPANSION: If not terminal, expand by adding a child

	if not node.is_terminal() and node.is_fully_expanded():

		node = _expand(node)

	elif not node.is_terminal() and not node.untried_moves.is_empty():

		node = _expand(node)

 

	# 3. SIMULATION: Play out the game randomly from this position

	var result = _simulate(node)

 

	# 4. BACKPROPAGATION: Update all ancestor nodes with the result

	node.backpropagate(result)

 

 

## SELECTION: Traverse the tree using UCB1 until we find a node to expand

func _select(node: MCTSNode) -> MCTSNode:

	var current = node

 

	while not current.is_terminal():

		if not current.is_fully_expanded():

			return current

		else:

			current = current.select_child()

 

	return current

 

 

## EXPANSION: Add a new child node

func _expand(node: MCTSNode) -> MCTSNode:

	var child = node.expand()

	return child if child else node

 

 

## SIMULATION: Play random moves until the game ends

func _simulate(node: MCTSNode) -> float:

	var state = node.state.clone()

	var moves_simulated = 0

	var max_simulation_depth = 200  # Prevent infinite loops

 

	while moves_simulated < max_simulation_depth:

		state.check_game_over()

		if state.game_over:

			break

 

		var legal_moves = state.get_legal_moves()

		if legal_moves.is_empty():

			break

 

		# Pick a random move

		var random_move = legal_moves[randi() % legal_moves.size()]

		state.apply_move(random_move)

		moves_simulated += 1

 

	# Return result from perspective of player who just moved at the node

	return _evaluate_result(state, node.player_just_moved)

 

 

## Evaluate the final game state and return a score

func _evaluate_result(state: GameState, player: int) -> float:

	state.check_game_over()

 

	if state.game_over:

		if state.winner == player:

			return 1.0  # Win

		elif state.winner == 1 - player:

			return 0.0  # Loss

		else:

			return 0.5  # Draw

	else:

		# Game not finished, use heuristic evaluation

		var eval_score = state.evaluate()

 

		# Normalize to [0, 1] range

		if player == 0:

			# White perspective

			return (eval_score + 100.0) / 200.0

		else:

			# Black perspective

			return (-eval_score + 100.0) / 200.0

 

 

## Print the search tree (for debugging)

func print_tree(max_depth: int = 3) -> void:

	if root:

		print("\n=== MCTS Tree ===")

		_print_node_recursive(root, 0, max_depth)

		print("=================\n")

 

 

func _print_node_recursive(node: MCTSNode, depth: int, max_depth: int) -> void:

	if depth > max_depth:

		return

 

	var indent = ""

	for i in range(depth):

		indent += "  "

 

	var move_str = "ROOT"

	if not node.move.is_empty():

		move_str = "(%d,%d)->(%d,%d)" % [

			node.move["from"].x,

			node.move["from"].y,

			node.move["to"].x,

			node.move["to"].y

		]

 

	var win_rate = (node.wins / node.visits * 100.0) if node.visits > 0 else 0.0

 

	print("%s%s | V:%d W:%.1f (%.1f%%)" % [

		indent,

		move_str,

		node.visits,

		node.wins,

		win_rate

	])

 

	# Sort children by visits for better readability

	var sorted_children = node.children.duplicate()

	sorted_children.sort_custom(func(a, b): return a.visits > b.visits)

 

	for child in sorted_children:

		_print_node_recursive(child, depth + 1, max_depth)
