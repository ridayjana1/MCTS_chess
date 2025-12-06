class_name GameState

extends RefCounted

 

## Represents a snapshot of the chess board state

## Used by MCTS to simulate games without affecting the real board

 

var board_data: Array[Array] = []  # 8x8 grid of piece data

var current_player: int = 0

var turn_number: int = 0

var pieces_white: Array[Dictionary] = []  # All white pieces

var pieces_black: Array[Dictionary] = []  # All black pieces

var king_white_pos: Vector2i = Vector2i(-1, -1)

var king_black_pos: Vector2i = Vector2i(-1, -1)

var is_check_white: bool = false

var is_check_black: bool = false

var game_over: bool = false

var winner: int = -1  # -1 = no winner, 0 = white, 1 = black, 2 = draw

 

 

func _init():

	# Initialize 8x8 board

	for i in range(8):

		board_data.append([])

		for j in range(8):

			board_data[i].append(null)

 

 

## Capture the current state from the game board

func capture_from_board(board_node: Node3D) -> void:

	var tiles = board_node.get_tree().get_nodes_in_group("Tile")

	pieces_white.clear()

	pieces_black.clear()

 

	# Reset board

	for i in range(8):

		for j in range(8):

			board_data[i][j] = null

 

	# Capture all pieces

	for tile in tiles:

		var pos = tile.board_position

		if pos.x < 0 or pos.x >= 8 or pos.y < 0 or pos.y >= 8:

			continue

 

		if tile.occupant:

			var piece_data = {

				"type": _get_piece_type(tile.occupant),

				"player": tile.occupant.player,

				"position": pos,

				"has_moved": tile.occupant.is_in_group("has_moved")

			}

 

			board_data[pos.x][pos.y] = piece_data

 

			if tile.occupant.player == 0:

				pieces_white.append(piece_data)

				if piece_data["type"] == "King":

					king_white_pos = pos

			else:

				pieces_black.append(piece_data)

				if piece_data["type"] == "King":

					king_black_pos = pos

 

	current_player = Game.current_player

	turn_number = Game.turn_num

 

 

## Get piece type as string

func _get_piece_type(piece: Node3D) -> String:

	if piece.is_in_group("Pawn"): return "Pawn"

	if piece.is_in_group("Rook"): return "Rook"

	if piece.is_in_group("Bishop"): return "Bishop"

	if piece.is_in_group("Knight"): return "Knight"

	if piece.is_in_group("King"): return "King"

	if piece.is_in_group("Queen"): return "Queen"

	return "Unknown"

 

 

## Clone this state (for simulation)

func clone() -> GameState:

	var new_state = GameState.new()

 

	# Deep copy board data

	for i in range(8):

		for j in range(8):

			if board_data[i][j] != null:

				new_state.board_data[i][j] = board_data[i][j].duplicate()

 

				if board_data[i][j]["player"] == 0:

					new_state.pieces_white.append(new_state.board_data[i][j])

				else:

					new_state.pieces_black.append(new_state.board_data[i][j])

 

	new_state.current_player = current_player

	new_state.turn_number = turn_number

	new_state.king_white_pos = king_white_pos

	new_state.king_black_pos = king_black_pos

	new_state.is_check_white = is_check_white

	new_state.is_check_black = is_check_black

	new_state.game_over = game_over

	new_state.winner = winner

 

	return new_state

 

 

## Get all legal moves for current player

func get_legal_moves() -> Array[Dictionary]:

	var moves: Array[Dictionary] = []

	var pieces = pieces_white if current_player == 0 else pieces_black

 

	for piece in pieces:

		var piece_moves = _get_piece_moves(piece)

		moves.append_array(piece_moves)

 

	return moves

 

 

## Get moves for a specific piece

func _get_piece_moves(piece: Dictionary) -> Array[Dictionary]:

	var moves: Array[Dictionary] = []

	var from_pos = piece["position"]

	var piece_type = piece["type"]

	var player = piece["player"]

	var direction = 1 if player == 0 else -1  # White moves up (negative), black moves down

 

	match piece_type:

		"Pawn":

			moves.append_array(_get_pawn_moves(from_pos, player, direction, piece["has_moved"]))

		"Rook":

			moves.append_array(_get_rook_moves(from_pos, player))

		"Bishop":

			moves.append_array(_get_bishop_moves(from_pos, player))

		"Knight":

			moves.append_array(_get_knight_moves(from_pos, player))

		"Queen":

			moves.append_array(_get_queen_moves(from_pos, player))

		"King":

			moves.append_array(_get_king_moves(from_pos, player))

 

	return moves

 

 

func _get_pawn_moves(from: Vector2i, player: int, direction: int, has_moved: bool) -> Array[Dictionary]:

	var moves: Array[Dictionary] = []

 

	# Forward move

	var forward = Vector2i(from.x - direction, from.y)

	if _is_valid_pos(forward) and board_data[forward.x][forward.y] == null:

		moves.append({"from": from, "to": forward, "type": "move"})

 

		# Double move from start

		if not has_moved:

			var double_forward = Vector2i(from.x - 2 * direction, from.y)

			if _is_valid_pos(double_forward) and board_data[double_forward.x][double_forward.y] == null:

				moves.append({"from": from, "to": double_forward, "type": "move"})

 

	# Capture diagonals

	for dy in [-1, 1]:

		var capture_pos = Vector2i(from.x - direction, from.y + dy)

		if _is_valid_pos(capture_pos) and board_data[capture_pos.x][capture_pos.y] != null:

			if board_data[capture_pos.x][capture_pos.y]["player"] != player:

				moves.append({"from": from, "to": capture_pos, "type": "capture"})

 

	return moves

 

 

func _get_rook_moves(from: Vector2i, player: int) -> Array[Dictionary]:

	var moves: Array[Dictionary] = []

	var directions = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]

 

	for dir in directions:

		moves.append_array(_get_line_moves(from, dir, player))

 

	return moves

 

 

func _get_bishop_moves(from: Vector2i, player: int) -> Array[Dictionary]:

	var moves: Array[Dictionary] = []

	var directions = [Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(1, 1)]

 

	for dir in directions:

		moves.append_array(_get_line_moves(from, dir, player))

 

	return moves

 

 

func _get_queen_moves(from: Vector2i, player: int) -> Array[Dictionary]:

	var moves: Array[Dictionary] = []

	moves.append_array(_get_rook_moves(from, player))

	moves.append_array(_get_bishop_moves(from, player))

	return moves

 

 

func _get_knight_moves(from: Vector2i, player: int) -> Array[Dictionary]:

	var moves: Array[Dictionary] = []

	var knight_offsets = [

		Vector2i(-2, -1), Vector2i(-2, 1), Vector2i(-1, -2), Vector2i(-1, 2),

		Vector2i(1, -2), Vector2i(1, 2), Vector2i(2, -1), Vector2i(2, 1)

	]

 

	for offset in knight_offsets:

		var to = from + offset

		if _is_valid_pos(to):

			if board_data[to.x][to.y] == null:

				moves.append({"from": from, "to": to, "type": "move"})

			elif board_data[to.x][to.y]["player"] != player:

				moves.append({"from": from, "to": to, "type": "capture"})

 

	return moves

 

 

func _get_king_moves(from: Vector2i, player: int) -> Array[Dictionary]:

	var moves: Array[Dictionary] = []

 

	for dx in range(-1, 2):

		for dy in range(-1, 2):

			if dx == 0 and dy == 0:

				continue

 

			var to = Vector2i(from.x + dx, from.y + dy)

			if _is_valid_pos(to):

				if board_data[to.x][to.y] == null:

					moves.append({"from": from, "to": to, "type": "move"})

				elif board_data[to.x][to.y]["player"] != player:

					moves.append({"from": from, "to": to, "type": "capture"})

 

	return moves

 

 

func _get_line_moves(from: Vector2i, direction: Vector2i, player: int) -> Array[Dictionary]:

	var moves: Array[Dictionary] = []

	var current = from + direction

 

	while _is_valid_pos(current):

		if board_data[current.x][current.y] == null:

			moves.append({"from": from, "to": current, "type": "move"})

		else:

			if board_data[current.x][current.y]["player"] != player:

				moves.append({"from": from, "to": current, "type": "capture"})

			break

		current += direction

 

	return moves

 

 

func _is_valid_pos(pos: Vector2i) -> bool:

	return pos.x >= 0 and pos.x < 8 and pos.y >= 0 and pos.y < 8

 

 

## Apply a move to this state (mutates the state)

func apply_move(move: Dictionary) -> void:

	var from = move["from"]

	var to = move["to"]

 

	var piece = board_data[from.x][from.y]

	if piece == null:

		return

 

	# Remove captured piece

	if board_data[to.x][to.y] != null:

		var captured = board_data[to.x][to.y]

		if captured["player"] == 0:

			pieces_white.erase(captured)

		else:

			pieces_black.erase(captured)

 

	# Move piece

	board_data[to.x][to.y] = piece

	board_data[from.x][from.y] = null

	piece["position"] = to

	piece["has_moved"] = true

 

	# Update king position

	if piece["type"] == "King":

		if piece["player"] == 0:

			king_white_pos = to

		else:

			king_black_pos = to

 

	# Switch player

	current_player = 1 - current_player

	turn_number += 1

 

 

## Evaluate the board position (positive = good for white, negative = good for black)

func evaluate() -> float:

	if game_over:

		if winner == 0:

			return 10000.0

		elif winner == 1:

			return -10000.0

		else:

			return 0.0

 

	var score = 0.0

 

	# Material count

	var piece_values = {

		"Pawn": 1.0,

		"Knight": 3.0,

		"Bishop": 3.0,

		"Rook": 5.0,

		"Queen": 9.0,

		"King": 0.0

	}

 

	for piece in pieces_white:

		score += piece_values.get(piece["type"], 0.0)

 

	for piece in pieces_black:

		score -= piece_values.get(piece["type"], 0.0)

 

	# Mobility (number of legal moves)

	var white_moves = 0

	var black_moves = 0

 

	for piece in pieces_white:

		white_moves += _get_piece_moves(piece).size()

 

	for piece in pieces_black:

		black_moves += _get_piece_moves(piece).size()

 

	score += (white_moves - black_moves) * 0.1

 

	return score

 

 

## Check if game is over

func check_game_over() -> void:

	var moves = get_legal_moves()

 

	if moves.is_empty():

		game_over = true

		# If in check, it's checkmate, otherwise stalemate

		if (current_player == 0 and is_check_white) or (current_player == 1 and is_check_black):

			winner = 1 - current_player  # Opponent wins

		else:

			winner = 2  # Draw

 

	# Check for insufficient material (simplified)

	if pieces_white.size() == 1 and pieces_black.size() == 1:

		game_over = true

		winner = 2  # Draw
