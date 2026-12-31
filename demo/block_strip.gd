class_name BlockStrip
extends Control
## The blocks of the song in the note editor, in the order they play. The chosen one has a frame, the playing one is lit, and a bar under a block says that
## it plays the same notes as the chosen one, in the part the cursor is in. Click one to choose it, or drag it elsewhere.

signal chosen(intBlock: int)
signal moved(intFrom: int, intTo: int)

const FLT_GAP: float = 3.0
const FLT_BAR: float = 4.0
## A drag starts after this many pixels.
const FLT_DRAG: float = 8.0
const FLT_WIDEST: float = 110.0
const INT_FONT: int = 13

var objDraft: SongDraft
var intChosen: int = 0
var intPart: int = 0
## The block that is heard, or -1.
var intPlaying: int = -1
var intPressed: int = -1
var fltPressedX: float = 0.0
var bolDragging: bool = false


func _draw() -> void:
	if objDraft == null or objDraft.objSong == null:
		return
	var fntHere: Font = get_theme_default_font()
	var pckAlike: PackedInt32Array = objDraft.sharing(intChosen, intPart)
	for intBlock: int in objDraft.block_count():
		var recBlock: Rect2 = Rect2(float(intBlock) * _wide(), 0.0, _wide() - FLT_GAP, size.y)
		draw_rect(recBlock, SongStrip.COL_PLAYING if intBlock == intPlaying else SongStrip.COL_BLOCK)
		if not pckAlike.is_empty() and (intBlock == intChosen or pckAlike.has(intBlock)):
			draw_rect(Rect2(recBlock.position.x, size.y - FLT_BAR, recBlock.size.x, FLT_BAR), TrackerView.COL_PARTS[intPart])
		if intBlock == intChosen:
			draw_rect(recBlock.grow(-1.0), Color.WHITE, false, 2.0)
		var strName: String = "%d %s" % [intBlock + 1, objDraft.objSong.arrSections[intBlock]]
		draw_string(fntHere, Vector2(recBlock.position.x + 3.0, size.y * 0.5 + 4.0), strName, HORIZONTAL_ALIGNMENT_CENTER, recBlock.size.x - 6.0, INT_FONT)
	if bolDragging:
		var intTo: int = _block_at(get_local_mouse_position().x)
		var fltX: float = float(intTo if intTo <= intPressed else intTo + 1) * _wide() - FLT_GAP * 0.5
		draw_line(Vector2(fltX, 0.0), Vector2(fltX, size.y), SongStrip.COL_WAITING, 3.0)


func _gui_input(objEvent: InputEvent) -> void:
	if objDraft == null:
		return
	var objMove: InputEventMouseMotion = objEvent as InputEventMouseMotion
	if objMove != null and intPressed >= 0:
		bolDragging = bolDragging or absf(objMove.position.x - fltPressedX) > FLT_DRAG
		queue_redraw()
	var objClick: InputEventMouseButton = objEvent as InputEventMouseButton
	if objClick == null or objClick.button_index != MOUSE_BUTTON_LEFT:
		return
	if objClick.pressed:
		if objClick.position.x < float(objDraft.block_count()) * _wide():
			intPressed = _block_at(objClick.position.x)
			fltPressedX = objClick.position.x
		return
	var intFrom: int = intPressed
	var bolMoved: bool = bolDragging
	intPressed = -1
	bolDragging = false
	queue_redraw()
	if bolMoved:
		moved.emit(intFrom, _block_at(objClick.position.x))
	elif intFrom >= 0:
		chosen.emit(intFrom)


func _wide() -> float:
	return minf(size.x / float(objDraft.block_count()), FLT_WIDEST)


func _block_at(fltX: float) -> int:
	return clampi(floori(fltX / _wide()), 0, objDraft.block_count() - 1)
