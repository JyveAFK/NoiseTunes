class_name SongStrip
extends Control
## The song's order list as a row of blocks, one for each four bars, with the playing one lit. Click one to jump there.

const COL_BLOCK: Color = Color(0.13, 0.08, 0.24)
const COL_HOVER: Color = Color(0.22, 0.13, 0.38)
const COL_PLAYING: Color = Color(0.75, 0.2, 0.85)
const COL_WAITING: Color = Color(1.0, 0.75, 0.3)
const FLT_GAP: float = 3.0
const INT_FONT: int = 13

var nodTunes: NoiseTunes


func _process(_fltDelta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not _is_shown():
		return
	var fntHere: Font = get_theme_default_font()
	var objNow: NoiseTunes.Place = nodTunes.place()
	var intHover: int = _block_at(get_local_mouse_position())
	for intBlock: int in objNow.objSong.arrOrder.size():
		var recBlock: Rect2 = _block_rect(intBlock)
		var colBlock: Color = COL_HOVER if intBlock == intHover else COL_BLOCK
		draw_rect(recBlock, COL_PLAYING if intBlock == objNow.intEntry else colBlock)
		if intBlock == nodTunes.intJump:
			draw_rect(recBlock.grow(-1.0), COL_WAITING, false, 2.0)
		draw_string(fntHere, Vector2(recBlock.position.x + 2.0, size.y * 0.5 + 5.0), objNow.objSong.arrSections[intBlock], HORIZONTAL_ALIGNMENT_CENTER,
			recBlock.size.x - 4.0, INT_FONT)


func _gui_input(objEvent: InputEvent) -> void:
	var objClick: InputEventMouseButton = objEvent as InputEventMouseButton
	if objClick == null or not objClick.pressed or objClick.button_index != MOUSE_BUTTON_LEFT or not _is_shown():
		return
	var intBlock: int = _block_at(objClick.position)
	# For a moment after a song ends, the blocks are still those of that one.
	if intBlock >= 0 and nodTunes.place().objSong.arrSections == nodTunes.objSong.arrSections:
		# In a pause those bars never end.
		nodTunes.jump_to(intBlock, nodTunes.bolPaused)


func _is_shown() -> bool:
	return nodTunes != null and nodTunes.objSong != null and (nodTunes.bolPlaying or nodTunes.bolStarting)


func _block_rect(intBlock: int) -> Rect2:
	var fltWide: float = size.x / float(nodTunes.place().objSong.arrOrder.size())
	return Rect2(float(intBlock) * fltWide, 0.0, fltWide - FLT_GAP, size.y)


## The block under a point, or -1.
func _block_at(vc2At: Vector2) -> int:
	if not Rect2(Vector2.ZERO, size).has_point(vc2At):
		return -1
	var intBlocks: int = nodTunes.place().objSong.arrOrder.size()
	return mini(int(vc2At.x / size.x * float(intBlocks)), intBlocks - 1)
