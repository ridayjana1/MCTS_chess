extends Game

@export var selected_piece: Node3D

signal promotion_requested(selected_piece)

@onready var piece_capture_audio = $Piece_capture
@onready var piece_move_audio = $Piece_move

signal new_turn

# Helper function, detects if the current player's king is in check.
func _own_king_is_in_check() -> bool:
	# Look through the current player's pieces and see if their king is checked
	for piece in get_tree().get_nodes_in_group(player_groups[current_player]):
		if piece_is_king(piece):
			return piece.piece_state(
				PieceStateFlag.CHECKED,
				Callable(self, "flag_is_enabled")
			)
	return false

# Helper function, determines which moves leaves the players king in check
func _move_leaves_king_in_check(piece: Piece, target_tile: Node3D) -> bool:
	# Save current state 
	var from_tile: Node3D = piece.get_parent()
	var captured_piece: Piece = target_tile.occupant

	# en passant
	var en_passant_victim: Piece = null
	var en_passant_tile: Node3D = null
	if piece.is_in_group("Pawn") and target_tile.en_passant_occupant and target_tile.en_passant_occupant != piece:
		en_passant_victim = target_tile.en_passant_occupant
		en_passant_tile = en_passant_victim.get_parent()

	# Fake move
	from_tile.occupant = null
	if en_passant_victim and en_passant_tile:
		en_passant_tile.occupant = null

	target_tile.occupant = piece

	# Recompute checks from the enemy pieces on this simulated position
	get_tree().call_group("Tile", "clear_checks")
	for enemy in get_tree().get_nodes_in_group(player_groups[(current_player + 1) % 2]):
		enemy.get_parent().discover_checks()

	var king_still_in_check := _own_king_is_in_check()

	# Undo fake move
	target_tile.occupant = captured_piece
	from_tile.occupant = piece
	if en_passant_victim and en_passant_tile:
		en_passant_tile.occupant = en_passant_victim

	# Restore check info for the actual, current board state
	get_tree().call_group("Tile", "clear_checks")
	for enemy in get_tree().get_nodes_in_group(player_groups[(current_player + 1) % 2]):
		enemy.get_parent().discover_checks()

	return king_still_in_check

func _on_ready() -> void:
	get_tree().call_group("Tile","find_neighbors")


## Selects the given piece
func _on_piece_clicked(new_selected_piece: Node3D) -> void:
	if selected_piece:
		
		# unselect piece by clicking on it again
		if new_selected_piece.piece_state(PieceStateFlag.SELECTED,Callable(self,"flag_is_enabled")):
			new_selected_piece.piece_state(PieceStateFlag.SELECTED,Callable(self,"unset_flag"))
			get_tree().call_group("Tile","clear_move_states")
			selected_piece = null

		# select tile by clicking an opponent piece
		elif not new_selected_piece.is_in_group(player_groups[current_player]):
			if new_selected_piece.piece_state(PieceStateFlag.THREATENED,Callable(self,"flag_is_enabled")):

				# To prevent capturing the king
				if piece_is_king(new_selected_piece):
					get_tree().change_scene_to_file("res://scenes/GameOver.tscn")
					return

				# Normal capture for non-king pieces
				new_selected_piece.piece_state(PieceStateFlag.CAPTURED,Callable(self,"set_flag"))
				new_selected_piece.get_parent().tile_selected.emit(new_selected_piece.get_parent())
				piece_capture_audio.play()

		# unselect the current piece and select the new piece
		elif new_selected_piece.player == selected_piece.player and new_selected_piece != selected_piece: 
			selected_piece.piece_state(PieceStateFlag.SELECTED,Callable(self,"unset_flag"))
			get_tree().call_group("Tile","clear_move_states")
			new_selected_piece.piece_state(PieceStateFlag.SELECTED,Callable(self,"set_flag"))
			new_selected_piece.piece_selected.emit()
			selected_piece = new_selected_piece
			
	# select the newly selected piece
	elif not selected_piece: 
		if not new_selected_piece.is_in_group(player_groups[current_player]):
			return
		selected_piece = new_selected_piece
		new_selected_piece.piece_state(PieceStateFlag.SELECTED,Callable(self,"set_flag"))
		new_selected_piece.piece_selected.emit()


func _on_tile_selected(tile: Node3D) -> void:
	
	# Do not allow any move that would leave our own king in check
	if _move_leaves_king_in_check(selected_piece, tile):
		return

	var proceed = true
	if selected_piece.is_in_group("Pawn") and tile.en_passant_occupant and tile.en_passant_occupant != selected_piece:
		tile.en_passant_occupant.piece_state(PieceStateFlag.CAPTURED, Callable(self, "set_flag"))
		piece_capture_audio.play()
	else:
		piece_move_audio.play()

	if tile.tile_state(TileStateFlag.SPECIAL, Callable(self, "flag_is_enabled")):
		var castling_king = selected_piece
		tile.castle.emit()
		proceed = false
		selected_piece = castling_king

	selected_piece.piece_state(PieceStateFlag.SELECTED, Callable(self, "unset_flag"))
	get_tree().call_group("Tile", "clear_move_states")
	selected_piece.disconnect_from_tile()
	selected_piece.get_parent().occupant = null

	tile.occupant = selected_piece
	selected_piece.reparent(tile)
	selected_piece.global_position = (
		tile.global_position * Vector3(1, 0, 1)
		+ selected_piece.global_position * Vector3(0, 1, 0)
	)
	selected_piece.connect_to_tile()

	if not selected_piece.is_in_group("has_moved"):
		selected_piece.add_to_group("has_moved")
		selected_piece.call("moved")

	if selected_piece.is_in_group("Pawn"):
		if selected_piece.is_in_group("Player_One") and not tile.neighboring_tiles[Direction.SOUTH]:
			selected_piece.remove_from_group("Pawn")
			promotion_requested.emit(selected_piece)

		if selected_piece.is_in_group("Player_Two") and not tile.neighboring_tiles[Direction.NORTH]:
			selected_piece.remove_from_group("Pawn")
			promotion_requested.emit(selected_piece)

	selected_piece = null
	if proceed:
		new_turn.emit()
# Helper function, determines if a player has any legal moves
func _current_player_has_any_legal_move() -> bool:
	var tiles: Array = get_tree().get_nodes_in_group("Tile")

	for tile in tiles:
		if tile.occupant and tile.occupant.is_in_group(player_groups[current_player]):
			var piece: Piece = tile.occupant

			# Simulate selecting this piece to generate pseudo-legal moves
			selected_piece = piece
			piece.piece_state(PieceStateFlag.SELECTED, Callable(self, "set_flag"))
			tile._on_occupant_selected()

			for target in tiles:
				if target._is_valid_move_state():
					# Ignore moves that would still leave our king in check
					if not _move_leaves_king_in_check(piece, target):
						# Clean up and report we found at least one legal move
						piece.piece_state(PieceStateFlag.SELECTED, Callable(self, "unset_flag"))
						selected_piece = null
						get_tree().call_group("Tile", "clear_move_states")
						return true

			# Clean up for this piece
			piece.piece_state(PieceStateFlag.SELECTED, Callable(self, "unset_flag"))
			selected_piece = null
			get_tree().call_group("Tile", "clear_move_states")

	return false


# Helper function to determine if a player has been checkmated
func is_checkmate() -> bool:
	if not _own_king_is_in_check():
		return false

	return not _current_player_has_any_legal_move()

func change_piece_resources(old_piece: Node3D, new_piece: PieceType):
	old_piece.find_child("Piece_Mesh").mesh = piece_mesh[new_piece]
	old_piece.find_child("Outline").mesh = piece_mesh[new_piece]
	old_piece.set_script(piece_script[new_piece])
	

func promote(promotion: PawnPromotion):
	var player_piece_abreviation = ["P1", "P2"]
	var piece_groups = selected_piece.get_groups()
	var piece_player = selected_piece.player
	
	match promotion:
		PawnPromotion.ROOK:
			change_piece_resources(selected_piece,PieceType.ROOK)
			selected_piece.add_to_group("Rook")
		PawnPromotion.BISHOP: 
			change_piece_resources(selected_piece,PieceType.BISHOP)
			selected_piece.add_to_group("Bishop")
		PawnPromotion.KNIGHT:
			change_piece_resources(selected_piece,PieceType.KNIGHT)
			selected_piece.add_to_group("Knight")
		PawnPromotion.QUEEN:
			change_piece_resources(selected_piece,PieceType.QUEEN)
			selected_piece.add_to_group("Queen")
	
	selected_piece.player = piece_player
	selected_piece.ready.emit()
