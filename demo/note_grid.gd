class_name NoteGrid
extends Control
## The notes of one block, as in a tracker: a row for each step, a column for each channel. Notes are typed on the computer's keyboard as on a piano, the
## lower octave on Z to M and the upper one on Q to U. It only shows and asks; SongEditor makes the changes.

signal typed(intNote: int)
## The same with shift held: only to be heard.
signal tried(intNote: int)
signal erased
## The cursor or the selection is somewhere else.
signal pointed

const FLT_LINE: float = 20.0
const FLT_LEFT: float = 34.0
const FLT_HEAD: float = 26.0
const FLT_NARROWEST: float = 58.0
const FLT_WIDEST: float = 110.0
const INT_FONT: int = 13
const INT_PAGE: int = 16
const INT_WHEEL: int = 4
const COL_BACK: Color = Color(0.03, 0.02, 0.07)
const COL_BAR: Color = Color(0.16, 0.12, 0.26, 0.55)
const COL_PLAYING: Color = Color(0.45, 0.13, 0.55, 0.75)
const COL_SELECTED: Color = Color(0.3, 0.45, 0.9, 0.35)
## Semitones above the C on the Z key, by the key's place, whatever letter is on it.
const DIC_PIANO: Dictionary[Key, int] = {KEY_Z: 0, KEY_S: 1, KEY_X: 2, KEY_D: 3, KEY_C: 4, KEY_V: 5, KEY_G: 6, KEY_B: 7, KEY_H: 8, KEY_N: 9, KEY_J: 10,
	KEY_M: 11, KEY_Q: 12, KEY_2: 13, KEY_W: 14, KEY_3: 15, KEY_E: 16, KEY_R: 17, KEY_5: 18, KEY_T: 19, KEY_6: 20, KEY_Y: 21, KEY_7: 22, KEY_U: 23,
	KEY_I: 24, KEY_9: 25, KEY_O: 26, KEY_0: 27, KEY_P: 28}

var arrColumns: Array[SongDraft.Column] = []
## Column (x) and row (y).
var vc2Cursor: Vector2i = Vector2i.ZERO
## The corner a selection was started from.
var vc2From: Vector2i = Vector2i.ZERO
## The row that is heard, or -1.
var intPlaying: int = -1
var intTop: int = 0
var bolSelecting: bool = false


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	resized.connect(_show_cursor)


func selection() -> Rect2i:
	var vc2Low: Vector2i = vc2Cursor.min(vc2From)
	return Rect2i(vc2Low, vc2Cursor.max(vc2From) - vc2Low + Vector2i.ONE)


func select(recCells: Rect2i) -> void:
	vc2From = recCells.position
	vc2Cursor = recCells.end - Vector2i.ONE
	_show_cursor()
	pointed.emit()


func select_all() -> void:
	select(Rect2i(0, 0, arrColumns.size(), NtPattern.INT_ROWS))


## Moves the cursor. The other corner of the selection stays with bolStretch, and else comes along.
func go(vc2To: Vector2i, bolStretch: bool = false) -> void:
	vc2Cursor = vc2To.clamp(Vector2i.ZERO, Vector2i(maxi(arrColumns.size() - 1, 0), NtPattern.INT_ROWS - 1))
	if not bolStretch:
		vc2From = vc2Cursor
	_show_cursor()
	pointed.emit()


func _show_cursor() -> void:
	intTop = clampi(intTop, maxi(vc2Cursor.y - _lines() + 1, 0), vc2Cursor.y)
	_scroll(0)


func _scroll(intBy: int) -> void:
	intTop = clampi(intTop + intBy, 0, maxi(NtPattern.INT_ROWS - _lines(), 0))
	queue_redraw()


## How many whole rows fit.
func _lines() -> int:
	return maxi(floori((size.y - FLT_HEAD) / FLT_LINE), 1)


func _wide() -> float:
	return clampf((size.x - FLT_LEFT) / float(maxi(arrColumns.size(), 1)), FLT_NARROWEST, FLT_WIDEST)


# ---------------------------------------------------------------- keys and mouse

func _gui_input(objEvent: InputEvent) -> void:
	if arrColumns.is_empty():
		return
	if objEvent is InputEventKey:
		var objKey: InputEventKey = objEvent
		if objKey.pressed and _press(objKey):
			accept_event()
	elif objEvent is InputEventMouseButton:
		_click(objEvent as InputEventMouseButton)
	elif objEvent is InputEventMouseMotion and bolSelecting:
		go(_cell_at((objEvent as InputEventMouseMotion).position), true)


## True if the key means something here.
func _press(objKey: InputEventKey) -> bool:
	if objKey.is_command_or_control_pressed() or objKey.alt_pressed:
		return false
	match objKey.keycode:
		KEY_UP:
			go(vc2Cursor + Vector2i.UP, objKey.shift_pressed)
		KEY_DOWN:
			go(vc2Cursor + Vector2i.DOWN, objKey.shift_pressed)
		KEY_LEFT:
			go(vc2Cursor + Vector2i.LEFT, objKey.shift_pressed)
		KEY_RIGHT:
			go(vc2Cursor + Vector2i.RIGHT, objKey.shift_pressed)
		KEY_TAB:
			go(Vector2i(posmod(vc2Cursor.x + (-1 if objKey.shift_pressed else 1), arrColumns.size()), vc2Cursor.y))
		KEY_PAGEUP:
			go(vc2Cursor + Vector2i.UP * INT_PAGE, objKey.shift_pressed)
		KEY_PAGEDOWN:
			go(vc2Cursor + Vector2i.DOWN * INT_PAGE, objKey.shift_pressed)
		KEY_HOME:
			go(Vector2i(vc2Cursor.x, 0), objKey.shift_pressed)
		KEY_END:
			go(Vector2i(vc2Cursor.x, NtPattern.INT_ROWS - 1), objKey.shift_pressed)
		KEY_DELETE, KEY_BACKSPACE:
			erased.emit()
		_:
			var intPlace: Key = objKey.physical_keycode if objKey.physical_keycode != KEY_NONE else objKey.keycode
			if intPlace != KEY_1 and not DIC_PIANO.has(intPlace):
				return false
			if objKey.echo:
				return true
			if objKey.shift_pressed:
				if intPlace != KEY_1:
					tried.emit(DIC_PIANO[intPlace])
			else:
				typed.emit(NtChannel.INT_OFF if intPlace == KEY_1 else DIC_PIANO[intPlace])
	return true


func _click(objClick: InputEventMouseButton) -> void:
	if objClick.pressed and objClick.button_index == MOUSE_BUTTON_WHEEL_UP:
		_scroll(-INT_WHEEL)
	elif objClick.pressed and objClick.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_scroll(INT_WHEEL)
	if objClick.button_index != MOUSE_BUTTON_LEFT:
		return
	bolSelecting = objClick.pressed and objClick.position.y >= FLT_HEAD
	if not objClick.pressed:
		return
	grab_focus()
	var vc2Cell: Vector2i = _cell_at(objClick.position)
	if bolSelecting:
		go(vc2Cell, objClick.shift_pressed)
	else:
		# A name selects its whole column, from the top so that it does not scroll away.
		vc2From = Vector2i(vc2Cell.x, NtPattern.INT_ROWS - 1)
		go(Vector2i(vc2Cell.x, 0), true)


func _cell_at(vc2At: Vector2) -> Vector2i:
	return Vector2i(clampi(floori((vc2At.x - FLT_LEFT) / _wide()), 0, arrColumns.size() - 1),
		clampi(intTop + floori((vc2At.y - FLT_HEAD) / FLT_LINE), 0, NtPattern.INT_ROWS - 1))


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COL_BACK)
	var fntHere: Font = get_theme_default_font()
	var fltWide: float = _wide()
	var recCells: Rect2i = selection()
	for intRow: int in range(intTop, mini(intTop + _lines() + 1, NtPattern.INT_ROWS)):
		var fltY: float = FLT_HEAD + float(intRow - intTop) * FLT_LINE
		if intRow % 4 == 0:
			draw_rect(Rect2(0.0, fltY, size.x, FLT_LINE), Color(COL_BAR, 1.0 if intRow % 16 == 0 else COL_BAR.a))
		if intRow == intPlaying:
			draw_rect(Rect2(0.0, fltY, size.x, FLT_LINE), COL_PLAYING)
		if intRow >= recCells.position.y and intRow < recCells.end.y:
			draw_rect(Rect2(FLT_LEFT + float(recCells.position.x) * fltWide, fltY, float(recCells.size.x) * fltWide, FLT_LINE), COL_SELECTED)
		if vc2Cursor.y == intRow:
			draw_rect(Rect2(FLT_LEFT + float(vc2Cursor.x) * fltWide, fltY, fltWide, FLT_LINE), Color(Color.WHITE, 1.0 if has_focus() else 0.4), false, 1.5)
		draw_string(fntHere, Vector2(8.0, fltY + 15.0), "%02d" % intRow, HORIZONTAL_ALIGNMENT_LEFT, -1.0, INT_FONT, Color(0.6, 0.6, 0.75))
		for intColumn: int in arrColumns.size():
			_draw_cell(fntHere, arrColumns[intColumn], intRow, Vector2(FLT_LEFT + float(intColumn) * fltWide + 4.0, fltY))
	draw_rect(Rect2(0.0, 0.0, size.x, FLT_HEAD), COL_BACK)
	for intColumn: int in arrColumns.size():
		draw_string(fntHere, Vector2(FLT_LEFT + float(intColumn) * fltWide + 4.0, 17.0), column_name(intColumn), HORIZONTAL_ALIGNMENT_LEFT, fltWide - 6.0,
			INT_FONT, TrackerView.COL_PARTS[arrColumns[intColumn].intPart])


## A note has a line under it that is as long as it is loud.
func _draw_cell(fntHere: Font, objColumn: SongDraft.Column, intRow: int, vc2At: Vector2) -> void:
	var colPart: Color = TrackerView.COL_PARTS[objColumn.intPart]
	var bolNote: bool = objColumn.objChannel.pckNotes[intRow] >= 0
	draw_string(fntHere, vc2At + Vector2(0.0, 14.0), TrackerView.cell(objColumn.objChannel, intRow), HORIZONTAL_ALIGNMENT_LEFT, -1.0, INT_FONT,
		Color(colPart, 1.0 if bolNote else 0.3))
	if bolNote:
		draw_rect(Rect2(vc2At + Vector2(0.0, FLT_LINE - 3.0), Vector2(26.0 * objColumn.objChannel.pckVolumes[intRow], 1.5)), Color(colPart, 0.6))


## "Snare", "Pad 2", "Lead".
func column_name(intColumn: int) -> String:
	var objColumn: SongDraft.Column = arrColumns[intColumn]
	var intSlot: int = objColumn.objChannel.intSlot
	if intSlot < 0:
		return "Hum"
	if objColumn.intPart == NtSong.Part.DRUMS:
		return SoundList.STR_TYPES[intSlot]
	var intNumber: int = 1
	for intOther: int in intColumn:
		if arrColumns[intOther].intPart == objColumn.intPart:
			intNumber += 1
	return NtSong.STR_PARTS[objColumn.intPart] + (" %d" % intNumber if intNumber > 1 else "")
