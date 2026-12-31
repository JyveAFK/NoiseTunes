class_name SongEditor
extends VBoxContainer
## The demo's third screen: changes the notes of a song, or writes one from nothing, and saves it in a file. The blocks of the song are at the top, the notes
## of the chosen one below. What it does to the song is in SongDraft. The song plays on while it is changed.

## The song is in a file of its own now.
signal saved(objSaved: NtSong)

const INT_LOUDEST: int = 64
## The octave of the Z key for each part, until it is changed: the bass plays lower than the rest.
const INT_OCTAVES: Array[int] = [4, 2, 4, 4, 4]

@onready var nodStrip: BlockStrip = $Strip
@onready var nodGrid: NoteGrid = $Grid
@onready var nodBlockName: LineEdit = $Blocks/BlockName
@onready var nodOwn: Button = $Blocks/Own
@onready var nodRemove: Button = $Blocks/Remove
@onready var nodLoop: CheckBox = $Blocks/Loop
@onready var nodOctave: SpinBox = $Notes/Octave
@onready var nodStepOn: CheckBox = $Notes/StepOn
@onready var nodStep: SpinBox = $Notes/Step
@onready var nodVolume: SpinBox = $Notes/Volume
@onready var nodPaste: Button = $Notes/Paste
@onready var nodUndo: Button = $Notes/Undo
@onready var nodRedo: Button = $Notes/Redo
@onready var nodBpm: SpinBox = $File/Bpm
@onready var nodName: LineEdit = $File/SongName
@onready var nodSave: Button = $File/Save
@onready var nodStatus: Label = $File/Status
@onready var nodPreview: NotePreview = $Preview

var nodTunes: NoiseTunes
var objDraft: SongDraft = SongDraft.new()
var objClip: SongDraft.Clip
var intBlock: int = 0
## The entry that was playing a moment ago.
var intLastEntry: int = 0
## By NtSong.Part.
var arrOctaves: Array[int] = INT_OCTAVES.duplicate()
var strMessage: String = ""


func _ready() -> void:
	nodStrip.objDraft = objDraft
	objDraft.changed.connect(_show_change)
	nodStrip.chosen.connect(choose)
	nodStrip.moved.connect(_move)
	$Blocks/Empty.pressed.connect(_add.bind(objDraft.add_empty))
	$Blocks/Repeat.pressed.connect(_add.bind(objDraft.repeat_block))
	$Blocks/CopyNew.pressed.connect(_add.bind(objDraft.copy_block))
	nodOwn.pressed.connect(func() -> void: objDraft.make_own(intBlock))
	nodRemove.pressed.connect(func() -> void: objDraft.remove_block(intBlock))
	nodBlockName.text_submitted.connect(func(_strText: String) -> void: nodGrid.grab_focus())
	nodBlockName.focus_exited.connect(func() -> void: objDraft.rename_block(intBlock, nodBlockName.text))
	nodLoop.toggled.connect(_set_loop)
	nodGrid.typed.connect(_type)
	nodGrid.tried.connect(_hear)
	nodStepOn.toggled.connect(func(bolOn: bool) -> void: nodStep.editable = bolOn)
	nodGrid.erased.connect(func() -> void: objDraft.clear_cells(intBlock, nodGrid.selection()))
	nodGrid.pointed.connect(_show_cell)
	nodOctave.value_changed.connect(func(fltValue: float) -> void: arrOctaves[_column().intPart] = int(fltValue))
	nodVolume.value_changed.connect(_set_volume)
	$Notes/Cut.pressed.connect(_cut)
	$Notes/Copy.pressed.connect(_copy)
	nodPaste.pressed.connect(_paste)
	$Notes/OctaveDown.pressed.connect(_shift.bind(-12))
	$Notes/Down.pressed.connect(_shift.bind(-1))
	$Notes/Up.pressed.connect(_shift.bind(1))
	$Notes/OctaveUp.pressed.connect(_shift.bind(12))
	nodUndo.pressed.connect(objDraft.undo)
	nodRedo.pressed.connect(objDraft.redo)
	nodBpm.value_changed.connect(func(fltValue: float) -> void: objDraft.set_bpm(fltValue))
	$File/New.pressed.connect(_start_empty)
	nodSave.pressed.connect(_save)
	nodName.text_submitted.connect(func(_strText: String) -> void: _save())
	for nodBox: SpinBox in [nodOctave, nodStep, nodVolume, nodBpm]:
		nodBox.get_line_edit().text_submitted.connect(func(_strText: String) -> void: nodGrid.grab_focus())
	if not OS.has_feature("editor"):
		nodSave.disabled = true
		nodSave.tooltip_text = "Saving works when the demo is run from Godot"


## Shows the screen, with the song that is playing, or this one if there is none. If the one it had is playing, or nothing is, it goes on with that.
func open(objOther: Callable) -> void:
	var objPlaying: NtSong = nodTunes.objSong if nodTunes.bolOn and not nodTunes.bolWaiting else null
	show()
	nodPreview.intRate = nodTunes.intRate
	if objDraft.objSong == null or (objPlaying != null and not _is_mine(objPlaying)):
		var bolLost: bool = objDraft.bolUnsaved
		var strBefore: String = objDraft.objSong.strTitle if bolLost else ""
		intBlock = nodTunes.intEntry if objPlaying != null else 0
		objDraft.open(objPlaying if objPlaying != null else objOther.call() as NtSong)
		if bolLost:
			strMessage = "Undo brings back %s, which was not saved" % ("the song before" if strBefore.is_empty() else strBefore)
		if objPlaying != null and not nodTunes.bolPaused:
			play()
	nodTunes.bolLoopEntry = nodLoop.button_pressed
	nodGrid.grab_focus()


func close() -> void:
	nodTunes.bolLoopEntry = false
	hide()


## Plays the song from the chosen block.
func play() -> void:
	intLastEntry = intBlock
	nodTunes.play_song(objDraft.objSong, true, 0.15, intBlock)


## Whether a playing song is the one that is worked on: only those have numbered blocks.
func _is_mine(objPlaying: NtSong) -> bool:
	return objPlaying != null and objPlaying.bolWritten and not objPlaying.pckBlocks.is_empty()


## Whether a text is being typed, where a space is a space.
func is_typing() -> bool:
	return nodName.has_focus() or nodBlockName.has_focus()


func _process(_fltDelta: float) -> void:
	if not is_visible_in_tree():
		return
	var bolHeard: bool = _is_mine(nodTunes.objSong) and nodTunes.bolPlaying and not nodTunes.bolWaiting
	var vc2Heard: Vector2i = nodTunes.heard() if bolHeard else Vector2i(-1, -1)
	var intPlaying: int = objDraft.objSong.pckBlocks.find(nodTunes.objSong.pckBlocks[vc2Heard.x]) if bolHeard else -1
	if intPlaying != nodStrip.intPlaying:
		nodStrip.intPlaying = intPlaying
		nodStrip.queue_redraw()
	var intRow: int = vc2Heard.y if intPlaying == intBlock else -1
	if intRow != nodGrid.intPlaying:
		nodGrid.intPlaying = intRow
		nodGrid.queue_redraw()
	# The buttons for the next and the previous block.
	if bolHeard and nodLoop.button_pressed and nodTunes.intJump < 0 and nodTunes.objRewrite == null and nodTunes.intEntry != intLastEntry:
		if nodTunes.objSong.pckBlocks == objDraft.objSong.pckBlocks:
			intBlock = nodTunes.intEntry
			_show()
		intLastEntry = nodTunes.intEntry


## Shortcuts, wherever the focus is but in a text.
func _shortcut_input(objEvent: InputEvent) -> void:
	var objKey: InputEventKey = objEvent as InputEventKey
	if not is_visible_in_tree() or objKey == null or not objKey.pressed or not objKey.is_command_or_control_pressed():
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	match objKey.keycode:
		KEY_C:
			_copy()
		KEY_X:
			_cut()
		KEY_V:
			_paste()
		KEY_A:
			nodGrid.select_all()
		KEY_Z:
			if objKey.shift_pressed:
				objDraft.redo()
			else:
				objDraft.undo()
		KEY_Y:
			objDraft.redo()
		KEY_UP:
			_shift(12 if objKey.shift_pressed else 1)
		KEY_DOWN:
			_shift(-12 if objKey.shift_pressed else -1)
		KEY_S:
			_save()
		_:
			return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- showing it

## The song is not as it was: shows it, and has the player go on with it.
func _show_change() -> void:
	strMessage = ""
	_show()
	if _is_mine(nodTunes.objSong) or _is_mine(nodTunes.objWaitingSong):
		nodTunes.update_song(objDraft.objSong)


func _show() -> void:
	intBlock = clampi(intBlock, 0, objDraft.block_count() - 1)
	nodStrip.intChosen = intBlock
	nodGrid.arrColumns = objDraft.columns(intBlock)
	if not nodBlockName.has_focus():
		nodBlockName.text = objDraft.objSong.arrSections[intBlock]
	if not nodName.has_focus():
		nodName.text = objDraft.objSong.strTitle
	nodBpm.set_value_no_signal(objDraft.objSong.fltBpm)
	nodOwn.disabled = not objDraft.is_shared(intBlock)
	nodRemove.disabled = objDraft.block_count() < 2
	nodUndo.disabled = objDraft.arrUndo.is_empty()
	nodRedo.disabled = objDraft.arrRedo.is_empty()
	nodPaste.disabled = objClip == null
	nodGrid.queue_redraw()
	_show_cell()


## What is under the cursor.
func _show_cell() -> void:
	var objColumn: SongDraft.Column = _column()
	var intRow: int = nodGrid.vc2Cursor.y
	nodStrip.intPart = objColumn.intPart
	nodStrip.queue_redraw()
	nodOctave.set_value_no_signal(arrOctaves[objColumn.intPart])
	if objColumn.objChannel.pckNotes[intRow] >= 0:
		nodVolume.set_value_no_signal(roundf(objColumn.objChannel.pckVolumes[intRow] * float(INT_LOUDEST)))
	nodStatus.text = _status(objColumn)


func _status(objColumn: SongDraft.Column) -> String:
	if not strMessage.is_empty():
		return strMessage
	var pckAlike: PackedInt32Array = objDraft.sharing(intBlock, objColumn.intPart)
	if pckAlike.is_empty():
		return ""
	var pckNames: PackedStringArray = PackedStringArray()
	for intOther: int in pckAlike:
		pckNames.append(str(intOther + 1))
	return "%s: a change here is also made in block %s" % [NtSong.STR_PARTS[objColumn.intPart], ", ".join(pckNames)]


func _say(strWhat: String) -> void:
	strMessage = strWhat
	nodStatus.text = strWhat


func _column() -> SongDraft.Column:
	nodGrid.vc2Cursor.x = clampi(nodGrid.vc2Cursor.x, 0, nodGrid.arrColumns.size() - 1)
	return nodGrid.arrColumns[nodGrid.vc2Cursor.x]


# ---------------------------------------------------------------- blocks

## Shows a block, and plays it if the chosen one is to go round.
func choose(intNew: int) -> void:
	strMessage = ""
	intBlock = intNew
	_show()
	nodGrid.grab_focus()
	if nodLoop.button_pressed:
		_hear_block()


func _hear_block() -> void:
	if _is_mine(nodTunes.objSong) and nodTunes.bolOn and not nodTunes.bolWaiting and nodTunes.intEntry != intBlock:
		intLastEntry = intBlock
		nodTunes.jump_to(intBlock, true)


func _set_loop(bolOn: bool) -> void:
	nodTunes.bolLoopEntry = bolOn
	if bolOn:
		_hear_block()


## Adds a block after the chosen one, in one of the draft's ways, and goes there.
func _add(cbHow: Callable) -> void:
	var intFrom: int = intBlock
	intBlock += 1
	cbHow.call(intFrom)
	choose(intBlock)


func _move(intFrom: int, intTo: int) -> void:
	intBlock = intTo
	objDraft.move_block(intFrom, intTo)
	choose(intTo)


# ---------------------------------------------------------------- notes

## Plays a key of the piano on the instrument the cursor is on, at the volume of the box. Returns its note.
func _hear(intKey: int) -> int:
	var intNote: int = mini(intKey + (int(nodOctave.value) + 1) * 12, SongDraft.INT_HIGHEST)
	nodPreview.strike(_column().objChannel, intNote, nodVolume.value / float(INT_LOUDEST))
	return intNote


func _type(intKey: int) -> void:
	strMessage = ""
	var vc2At: Vector2i = nodGrid.vc2Cursor
	var fltVolume: float = nodVolume.value / float(INT_LOUDEST)
	var intNote: int = intKey if intKey == NtChannel.INT_OFF else _hear(intKey)
	objDraft.put_note(intBlock, vc2At.y, vc2At.x, intNote, fltVolume)
	nodGrid.go(vc2At + Vector2i.DOWN * (int(nodStep.value) if nodStepOn.button_pressed else 0))


func _copy() -> void:
	objClip = objDraft.copy_cells(intBlock, nodGrid.selection())
	nodPaste.disabled = false
	_say("Copied %d rows of %d channels. Paste puts them in at the cursor, in any block." % [objClip.intRows, objClip.arrChannels.size()])


func _cut() -> void:
	_copy()
	objDraft.clear_cells(intBlock, nodGrid.selection())


## What was put in is selected, so that it can be moved up or down in pitch.
func _paste() -> void:
	if objClip == null:
		return
	var recCells: Rect2i = nodGrid.selection()
	nodGrid.select(objDraft.paste_cells(intBlock, recCells.position.y, recCells.position.x, objClip))
	_say("Pasted. The pitch buttons move it up or down.")


func _shift(intBy: int) -> void:
	objDraft.shift_cells(intBlock, nodGrid.selection(), intBy)


## For the notes that are selected, and for those typed from now on.
func _set_volume(fltValue: float) -> void:
	objDraft.set_volume(intBlock, nodGrid.selection(), fltValue / float(INT_LOUDEST))


# ---------------------------------------------------------------- the song

func _start_empty() -> void:
	intBlock = 0
	nodGrid.go(Vector2i.ZERO)
	objDraft.start_empty()
	_say("An empty song with the same instruments. Undo brings back the one before.")
	nodGrid.grab_focus()


## Into the file it came from if it keeps its name, else into a new one.
func _save() -> void:
	if nodSave.disabled:
		return
	var strNew: String = nodName.text
	var bolSame: bool = not objDraft.strFile.is_empty() and objDraft.strFile == NoiseTunes.song_path(strNew)
	var objSaved: NtSong = nodTunes.save_song(objDraft.objSong, strNew, bolSame)
	if objSaved == null:
		_say("Not saved: give the song a name that no other has yet")
		return
	objDraft.set_saved(objSaved)
	nodGrid.grab_focus()
	_say("Saved as songs/%s" % objSaved.resource_path.get_file())
	saved.emit(objSaved)
