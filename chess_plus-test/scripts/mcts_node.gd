class_name MCTSNode

extends RefCounted

 

## Represents a node in the MCTS tree

## Each node is a game state + the move that led to it

 

var state: GameState  # The game state at this node

var parent: MCTSNode = null  # Parent node

var children: Array[MCTSNode] = []  # Child nodes

var move: Dictionary = {}  # The move that led to this state from parent

var visits: int = 0  # Number of times this node was visited

var wins: float = 0.0  # Total wins/score from simulations

var untried_moves: Array[Dictionary] = []  # Moves not yet explored

var player_just_moved: int = -1  # Player who just moved to reach this state

 

 

func _init(game_state: GameState, parent_node: MCTSNode = null, move_made: Dictionary = {}):

	state = game_state

	parent = parent_node

	move = move_made

	player_just_moved = 1 - state.current_player  # The player who made the move to get here

	untried_moves = state.get_legal_moves()

 

 

## UCB1 formula: balances exploration vs exploitation

func uct_value() -> float:

	if visits == 0:

		return INF  # Unvisited nodes have infinite value

 

	var exploitation = wins / float(visits)

	var exploration = sqrt(2.0 * log(parent.visits) / float(visits))

 

	return exploitation + exploration

 

 

## Select a child node using UCB1

func select_child() -> MCTSNode:

	var best_child: MCTSNode = null

	var best_value = -INF

 

	for child in children:

		var value = child.uct_value()

		if value > best_value:

			best_value = value

			best_child = child

 

	return best_child

 

 

## Add a new child node by trying an unexplored move

func expand() -> MCTSNode:

	if untried_moves.is_empty():

		return null

 

	var move_to_try = untried_moves.pop_back()

	var next_state = state.clone()

	next_state.apply_move(move_to_try)

 

	var child_node = MCTSNode.new(next_state, self, move_to_try)

	children.append(child_node)

 

	return child_node

 

 

## Update this node's statistics with simulation result

func backpropagate(result: float) -> void:

	visits += 1

	wins += result

 

	if parent:

		parent.backpropagate(result)

 

 

## Check if this node is fully expanded

func is_fully_expanded() -> bool:

	return untried_moves.is_empty()

 

 

## Check if this is a terminal node (game over)

func is_terminal() -> bool:

	state.check_game_over()

	return state.game_over

 

 

## Get the best child based on visit count (for final move selection)

func get_most_visited_child() -> MCTSNode:

	var best_child: MCTSNode = null

	var most_visits = -1

 

	for child in children:

		if child.visits > most_visits:

			most_visits = child.visits

			best_child = child

 

	return best_child

 

 

## Get the best child based on win rate

func get_best_win_rate_child() -> MCTSNode:

	var best_child: MCTSNode = null

	var best_rate = -INF

 

	for child in children:

		if child.visits > 0:

			var win_rate = child.wins / float(child.visits)

			if win_rate > best_rate:

				best_rate = win_rate

				best_child = child

 

	return best_child

 

 

## Debug: Print tree statistics

func print_tree(depth: int = 0) -> void:

	var indent = ""

	for i in range(depth):

		indent += "  "

 

	var move_str = ""

	if not move.is_empty():

		move_str = "Move: (%d,%d)->(%d,%d)" % [move["from"].x, move["from"].y, move["to"].x, move["to"].y]

 

	print("%s%s | Visits: %d | Wins: %.2f | WinRate: %.2f%%" % [

		indent,

		move_str if not move.is_empty() else "ROOT",

		visits,

		wins,

		(wins / visits * 100.0) if visits > 0 else 0.0

	])

 

	for child in children:

		child.print_tree(depth + 1)
