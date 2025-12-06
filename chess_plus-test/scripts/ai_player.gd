class_name AIPlayer

extends Node

 

## AI Player that uses MCTS to play chess

## Add this as a child of your Board node in the scene

 

@export var ai_player_id: int = 1  # Which player is AI? 0 = Player One (white), 1 = Player Two (black)

@export var thinking_time_ms: float = 2000.0  # How long AI thinks (in milliseconds)

@export var max_iterations: int = 1000  # Maximum MCTS iterations

@export var enabled: bool = true  # Enable/disable AI

 

var board: Node3D = null

var is_thinking: bool = false

var current_best_move: Dictionary = {}

 

 

func _ready() -> void:

	# Get reference to the board

	board = get_parent()

	if not board:

		push_error("AIPlayer must be a child of the Board node!")

		return

 

	# Connect to the board's new_turn signal

	if board.has_signal("new_turn"):

		board.new_turn.connect(_on_new_turn)

		print("AI Player initialized for Player %d" % (ai_player_id + 1))

	else:

		push_error("Board doesn't have 'new_turn' signal!")

 

 

func _on_new_turn() -> void:

	print("DEBUG: new_turn signal received! Current player: %d, AI player: %d, Enabled: %s, Global AI: %s" % [Game.current_player, ai_player_id, enabled, Global.ai_enabled])

 

	# Check if AI is globally enabled (from menu)

	if not Global.ai_enabled:

		print("DEBUG: AI is globally disabled from menu")

		return



 

	# Check if it's AI's turn

	if Game.current_player == ai_player_id:

		print("\n=== AI Player %d's Turn ===" % (ai_player_id + 1))

		_think_and_move()

 

 

func _think_and_move() -> void:

	if is_thinking:

		return

 

	is_thinking = true

 

	# Small delay so player can see the board state

	await get_tree().create_timer(0.5).timeout

 

	# Capture current game state

	var game_state = GameState.new()

	game_state.capture_from_board(board)

 

	print("AI captured board state: %d white pieces, %d black pieces" % [

		game_state.pieces_white.size(),

		game_state.pieces_black.size()

	])

 

	# Check if there are legal moves

	var legal_moves = game_state.get_legal_moves()

	if legal_moves.is_empty():

		print("AI has no legal moves!")

		is_thinking = false

		return

 

	print("AI has %d legal moves available" % legal_moves.size())

 

	# Run MCTS to find best move

	var mcts = MCTS.new(max_iterations, thinking_time_ms)

	var best_move = mcts.search(game_state)

 

	# Optional: Print search tree for debugging

	# mcts.print_tree(2)

 

	if best_move.is_empty():

		print("ERROR: MCTS returned no move!")

		is_thinking = false

		return

 

	# Execute the move

	_execute_move(best_move)

 

	is_thinking = false

 

 

func _execute_move(move: Dictionary) -> void:

	var from_pos = move["from"]

	var to_pos = move["to"]

 

	print("AI executing move: (%d,%d) -> (%d,%d)" % [from_pos.x, from_pos.y, to_pos.x, to_pos.y])

 

	# Find the tiles

	var from_tile = _find_tile_at_position(from_pos)

	var to_tile = _find_tile_at_position(to_pos)

 

	if not from_tile or not to_tile:

		push_error("AI couldn't find tiles for move!")

		return

 

	if not from_tile.occupant:

		push_error("AI trying to move from empty tile!")

		return

 

	# Simulate clicking the piece to select it

	var piece = from_tile.occupant

	board._on_piece_clicked(piece)

 

	# Small delay for visual feedback

	await get_tree().create_timer(0.3).timeout

 

	# Simulate clicking the destination tile

	board._on_tile_selected(to_tile)

 

	print("AI move executed successfully!")

 

 

func _find_tile_at_position(pos: Vector2i) -> Node3D:

	var tiles = get_tree().get_nodes_in_group("Tile")

 

	for tile in tiles:

		if tile.board_position == pos:

			return tile

 

	return null

 

 

## Public function to trigger AI move manually (for testing)

func make_move() -> void:

	if Game.current_player == ai_player_id:

		_think_and_move()

	else:

		print("Not AI's turn! Current player: %d, AI player: %d" % [Game.current_player, ai_player_id])

 

 

## Change which player the AI controls

func set_ai_player(player_id: int) -> void:

	ai_player_id = player_id

	print("AI now controls Player %d" % (player_id + 1))

 

 

## Adjust AI thinking time

func set_thinking_time(time_ms: float) -> void:

	thinking_time_ms = time_ms

	print("AI thinking time set to %.1f ms" % time_ms)

 

 

## Enable/disable AI

func toggle_ai(enable: bool) -> void:

	enabled = enable

	print("AI %s" % ("enabled" if enabled else "disabled"))
