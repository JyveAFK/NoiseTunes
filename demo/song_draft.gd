class_name SongDraft
extends RefCounted
## The song that the note editor is working on, and everything that can be done to it, each of which can be undone. The song is made of blocks, four bars each:
## the entries of its order. A block is a pattern for each part. Two blocks that share a pattern play the same notes, so a change to one is heard in both.
##
## Every block has all the channels that the song's instruments give, so that there is a place for a note anywhere.

const INT_UNDO: int = 100
const INT_LOWEST: int = 12
const INT_HIGHEST: int = 119

## Changed in any way.
signal changed

var objSong: NtSong
## The file it was opened from or saved to, or empty.
var strFile: String = ""
var bolUnsaved: bool = false
## Blocks get numbers of their own, so that the player can follow one that is moved.
var intNextBlock: int = 0
## Four empty bars with every channel there is, by NtSong.Part.
var arrBlank: Array[NtPattern] = []
var arrUndo: Array[Step] = []
var arrRedo: Array[Step] = []


## A column of the grid: a channel of one of a block's patterns.
class Column:
	var intPart: int = 0
	var objPattern: NtPattern
	var objChannel: NtChannel


## Some rows of some channels, copied.
class Clip:
	var intRows: int = 0
	var arrChannels: Array[NtChannel] = []


## The song as it was before a change.
class Step:
	var objSong: NtSong
	var strFile: String = ""
	var bolUnsaved: bool = false


# ---------------------------------------------------------------- opening

## Works on a copy of this song from now on. The one before comes back with undo().
func open(objFrom: NtSong) -> void:
	if objSong != null:
		_remember()
	objSong = objFrom.copy()
	strFile = objSong.strFile
	bolUnsaved = false
	arrBlank = _find_blank()
	_fill_blocks()
	changed.emit()


## An empty song with the instruments, key and tempo of this one.
func start_empty() -> void:
	_remember()
	objSong = objSong.copy()
	objSong.strTitle = ""
	objSong.arrOrder.clear()
	objSong.arrSections.clear()
	objSong.pckBlocks.clear()
	strFile = ""
	_put_block(0, _blank_block(), "Part 1")
	_done()


## The channels of a style's song, with the instruments this song really has.
func _find_blank() -> Array[NtPattern]:
	var arrOut: Array[NtPattern] = NtComposer.blank_entry(objSong.resStyle, objSong.intSeed)
	for intPart: int in NtSong.INT_PARTS:
		var dicSeen: Dictionary[int, bool] = {}
		for arrEntry: Array in objSong.arrOrder:
			var objPattern: NtPattern = arrEntry[intPart]
			if objPattern == null:
				continue
			var arrOwn: Array[NtChannel] = own_channels(objPattern)
			for intOf: int in arrOwn.size():
				var intKey: int = _key(arrOwn, intOf, intPart)
				if dicSeen.has(intKey):
					continue
				dicSeen[intKey] = true
				_take_channel(arrOut[intPart], arrOwn[intOf], intKey, intPart)
	return arrOut


## Puts an empty copy of a channel in a blank pattern, in the place of the one for the same job if there is one.
func _take_channel(objBlank: NtPattern, objFrom: NtChannel, intKey: int, intPart: int) -> void:
	var objNew: NtChannel = objFrom.copy()
	objNew.clear()
	var arrOwn: Array[NtChannel] = own_channels(objBlank)
	for intOf: int in arrOwn.size():
		if _key(arrOwn, intOf, intPart) == intKey:
			var intAt: int = objBlank.arrChannels.find(arrOwn[intOf])
			objBlank.arrChannels[intAt] = objNew
			for objEcho: NtChannel in objBlank.arrChannels:
				if objEcho.intEchoOf == intAt:
					objEcho.resPatch = objNew.resPatch
			return
	objBlank.arrChannels.append(objNew)


## What tells the channels of a part apart: a drum's slot, or its place among the others.
static func _key(arrOwn: Array[NtChannel], intOf: int, intPart: int) -> int:
	return arrOwn[intOf].intSlot if intPart == NtSong.Part.DRUMS else intOf


## The channels that have notes of their own, and are not an echo.
static func own_channels(objPattern: NtPattern) -> Array[NtChannel]:
	var arrOut: Array[NtChannel] = []
	for objChannel: NtChannel in objPattern.arrChannels:
		if objChannel.intEchoOf < 0:
			arrOut.append(objChannel)
	return arrOut


## Gives every block all of the channels. Blocks that are alike in every part stay so.
func _fill_blocks() -> void:
	objSong.pckBlocks.clear()
	var dicAlike: Dictionary[Array, Array] = {}
	for intBlock: int in objSong.arrOrder.size():
		objSong.pckBlocks.append(intNextBlock)
		intNextBlock += 1
		var arrEntry: Array = objSong.arrOrder[intBlock]
		if dicAlike.has(arrEntry):
			objSong.arrOrder[intBlock] = dicAlike[arrEntry].duplicate()
			continue
		var arrBefore: Array = arrEntry.duplicate()
		for intPart: int in NtSong.INT_PARTS:
			if arrEntry[intPart] == null:
				arrEntry[intPart] = arrBlank[intPart].copy()
			else:
				_fill_pattern(arrEntry[intPart], intPart)
		dicAlike[arrBefore] = arrEntry


func _fill_pattern(objPattern: NtPattern, intPart: int) -> void:
	var arrOwn: Array[NtChannel] = own_channels(objPattern)
	var dicHas: Dictionary[int, bool] = {}
	for intOf: int in arrOwn.size():
		dicHas[_key(arrOwn, intOf, intPart)] = true
	var arrWanted: Array[NtChannel] = own_channels(arrBlank[intPart])
	for intOf: int in arrWanted.size():
		if not dicHas.has(_key(arrWanted, intOf, intPart)):
			objPattern.arrChannels.append(arrWanted[intOf].copy())


# ---------------------------------------------------------------- undoing

func _now() -> Step:
	var objStep: Step = Step.new()
	objStep.objSong = objSong.copy()
	objStep.strFile = strFile
	objStep.bolUnsaved = bolUnsaved
	return objStep


func _remember() -> void:
	arrUndo.append(_now())
	arrRedo.clear()
	if arrUndo.size() > INT_UNDO:
		arrUndo.pop_front()


func _done() -> void:
	bolUnsaved = true
	changed.emit()


func undo() -> void:
	_go_back(arrUndo, arrRedo)


func redo() -> void:
	_go_back(arrRedo, arrUndo)


func _go_back(arrFrom: Array[Step], arrTo: Array[Step]) -> void:
	if arrFrom.is_empty():
		return
	arrTo.append(_now())
	var objStep: Step = arrFrom.pop_back()
	objSong = objStep.objSong
	strFile = objStep.strFile
	bolUnsaved = objStep.bolUnsaved
	arrBlank = _find_blank()
	changed.emit()


## It is in this file now, under this name. What undo() brings back is not.
func set_saved(objSaved: NtSong) -> void:
	objSong.strTitle = objSaved.strTitle
	strFile = objSaved.resource_path
	bolUnsaved = false
	for objStep: Step in arrUndo + arrRedo:
		objStep.bolUnsaved = true


# ---------------------------------------------------------------- blocks

func block_count() -> int:
	return objSong.arrOrder.size()


func _blank_block() -> Array[NtPattern]:
	var arrOut: Array[NtPattern] = []
	for objPattern: NtPattern in arrBlank:
		arrOut.append(objPattern.copy())
	return arrOut


func _put_block(intAt: int, arrEntry: Array[NtPattern], strName: String) -> void:
	objSong.arrOrder.insert(intAt, arrEntry)
	objSong.arrSections.insert(intAt, strName)
	objSong.pckBlocks.insert(intAt, intNextBlock)
	intNextBlock += 1


## An empty block after this one.
func add_empty(intBlock: int) -> void:
	_remember()
	_put_block(intBlock + 1, _blank_block(), "Part %d" % (block_count() + 1))
	_done()


## The same block once more after this one: a change to either is made in both.
func repeat_block(intBlock: int) -> void:
	_remember()
	var arrSame: Array[NtPattern] = []
	arrSame.assign(objSong.arrOrder[intBlock])
	_put_block(intBlock + 1, arrSame, objSong.arrSections[intBlock])
	_done()


## A copy of this block after it, to be changed by itself.
func copy_block(intBlock: int) -> void:
	_remember()
	var arrNew: Array[NtPattern] = []
	for objPattern: NtPattern in objSong.arrOrder[intBlock]:
		arrNew.append(objPattern.copy())
	_put_block(intBlock + 1, arrNew, objSong.arrSections[intBlock])
	_done()


## Whether any other block plays one of this block's patterns.
func is_shared(intBlock: int) -> bool:
	for intPart: int in NtSong.INT_PARTS:
		if not sharing(intBlock, intPart).is_empty():
			return true
	return false


## The other blocks that play the same pattern for a part.
func sharing(intBlock: int, intPart: int) -> PackedInt32Array:
	var pckOut: PackedInt32Array = PackedInt32Array()
	for intOther: int in block_count():
		if intOther != intBlock and objSong.arrOrder[intOther][intPart] == objSong.arrOrder[intBlock][intPart]:
			pckOut.append(intOther)
	return pckOut


## From now on a change to this block is heard in no other.
func make_own(intBlock: int) -> void:
	if not is_shared(intBlock):
		return
	_remember()
	for intPart: int in NtSong.INT_PARTS:
		if not sharing(intBlock, intPart).is_empty():
			objSong.arrOrder[intBlock][intPart] = objSong.arrOrder[intBlock][intPart].copy()
	_done()


func move_block(intFrom: int, intTo: int) -> void:
	if intFrom == intTo or intTo < 0 or intTo >= block_count():
		return
	_remember()
	var arrEntry: Array = objSong.arrOrder.pop_at(intFrom)
	objSong.arrOrder.insert(intTo, arrEntry)
	var strName: String = objSong.arrSections.pop_at(intFrom)
	objSong.arrSections.insert(intTo, strName)
	var intNumber: int = objSong.pckBlocks[intFrom]
	objSong.pckBlocks.remove_at(intFrom)
	objSong.pckBlocks.insert(intTo, intNumber)
	_done()


## The last one stays.
func remove_block(intBlock: int) -> void:
	if block_count() < 2:
		return
	_remember()
	objSong.arrOrder.remove_at(intBlock)
	objSong.arrSections.remove_at(intBlock)
	objSong.pckBlocks.remove_at(intBlock)
	_done()


func rename_block(intBlock: int, strName: String) -> void:
	if strName == objSong.arrSections[intBlock]:
		return
	_remember()
	objSong.arrSections[intBlock] = strName
	_done()


func set_bpm(fltBpm: float) -> void:
	if is_equal_approx(fltBpm, objSong.fltBpm):
		return
	_remember()
	objSong.fltBpm = fltBpm
	_done()


# ---------------------------------------------------------------- notes

## A block's channels from left to right. The echoes are left out, as they follow by themselves.
func columns(intBlock: int) -> Array[Column]:
	var arrOut: Array[Column] = []
	for intPart: int in NtSong.INT_PARTS:
		var objPattern: NtPattern = objSong.arrOrder[intBlock][intPart]
		var arrOwn: Array[NtChannel] = own_channels(objPattern)
		if intPart == NtSong.Part.DRUMS:
			arrOwn.sort_custom(func(objA: NtChannel, objB: NtChannel) -> bool: return objA.intSlot < objB.intSlot)
		for objChannel: NtChannel in arrOwn:
			var objColumn: Column = Column.new()
			objColumn.intPart = intPart
			objColumn.objPattern = objPattern
			objColumn.objChannel = objChannel
			arrOut.append(objColumn)
	return arrOut


## Puts in a note, or NtChannel.INT_OFF to end one. An effect that is there stays.
func put_note(intBlock: int, intRow: int, intColumn: int, intNote: int, fltVolume: float) -> void:
	_remember()
	var objColumn: Column = columns(intBlock)[intColumn]
	objColumn.objChannel.put(intRow, intNote, 0.0 if intNote == NtChannel.INT_OFF else fltVolume)
	_follow([objColumn])
	_done()


## Rows down and columns across.
func clear_cells(intBlock: int, recCells: Rect2i) -> void:
	_remember()
	var arrTouched: Array[Column] = _columns_in(intBlock, recCells)
	for objColumn: Column in arrTouched:
		for intRow: int in range(recCells.position.y, recCells.end.y):
			objColumn.objChannel.put(intRow, NtChannel.INT_EMPTY, 0.0)
			objColumn.objChannel.put_fx(intRow, NtChannel.Fx.NONE, 0)
	_follow(arrTouched)
	_done()


func copy_cells(intBlock: int, recCells: Rect2i) -> Clip:
	var objClip: Clip = Clip.new()
	objClip.intRows = recCells.size.y
	for objColumn: Column in _columns_in(intBlock, recCells):
		var objPart: NtChannel = NtChannel.new(null, recCells.size.y)
		for intRow: int in recCells.size.y:
			_copy_cell(objColumn.objChannel, recCells.position.y + intRow, objPart, intRow)
		objClip.arrChannels.append(objPart)
	return objClip


## Puts copied notes in from this row and column on, over what is there. What does not fit is left out. Returns the cells it filled.
func paste_cells(intBlock: int, intRow: int, intColumn: int, objClip: Clip) -> Rect2i:
	_remember()
	var recTo: Rect2i = Rect2i(intColumn, intRow, objClip.arrChannels.size(), objClip.intRows)
	recTo = recTo.intersection(Rect2i(0, 0, columns(intBlock).size(), NtPattern.INT_ROWS))
	var arrTouched: Array[Column] = _columns_in(intBlock, recTo)
	for intOf: int in arrTouched.size():
		for intDown: int in recTo.size.y:
			_copy_cell(objClip.arrChannels[intOf], intDown, arrTouched[intOf].objChannel, intRow + intDown)
	_follow(arrTouched)
	_done()
	return recTo


## Moves notes up or down by so many semitones. Drums stay as they are, unless there is nothing else.
func shift_cells(intBlock: int, recCells: Rect2i, intBy: int) -> void:
	_remember()
	var arrTouched: Array[Column] = _columns_in(intBlock, recCells)
	var bolOnlyDrums: bool = arrTouched.all(func(objOne: Column) -> bool: return objOne.intPart == NtSong.Part.DRUMS)
	for objColumn: Column in arrTouched:
		if objColumn.intPart == NtSong.Part.DRUMS and not bolOnlyDrums:
			continue
		for intRow: int in range(recCells.position.y, recCells.end.y):
			var intNote: int = objColumn.objChannel.pckNotes[intRow]
			if intNote >= 0:
				objColumn.objChannel.pckNotes[intRow] = clampi(intNote + intBy, INT_LOWEST, INT_HIGHEST)
	_follow(arrTouched)
	_done()


func set_volume(intBlock: int, recCells: Rect2i, fltVolume: float) -> void:
	_remember()
	var arrTouched: Array[Column] = _columns_in(intBlock, recCells)
	for objColumn: Column in arrTouched:
		for intRow: int in range(recCells.position.y, recCells.end.y):
			if objColumn.objChannel.pckNotes[intRow] >= 0:
				objColumn.objChannel.pckVolumes[intRow] = fltVolume
	_follow(arrTouched)
	_done()


func _columns_in(intBlock: int, recCells: Rect2i) -> Array[Column]:
	return columns(intBlock).slice(recCells.position.x, recCells.end.x)


static func _copy_cell(objFrom: NtChannel, intFrom: int, objTo: NtChannel, intTo: int) -> void:
	objTo.pckNotes[intTo] = objFrom.pckNotes[intFrom]
	objTo.pckVolumes[intTo] = objFrom.pckVolumes[intFrom]
	objTo.pckFx[intTo] = objFrom.pckFx[intFrom]
	objTo.pckValues[intTo] = objFrom.pckValues[intFrom]


## What goes with a change by itself: the echoes, and the other parts that duck under the kick.
func _follow(arrTouched: Array[Column]) -> void:
	for objColumn: Column in arrTouched:
		objColumn.objPattern.refresh_echoes()
		if objColumn.intPart == NtSong.Part.DRUMS and objColumn.objChannel.intSlot == NtStyle.Slot.KICK:
			_duck_under(objColumn)


func _duck_under(objKick: Column) -> void:
	var pckKicks: PackedInt32Array = PackedInt32Array()
	for intRow: int in NtPattern.INT_ROWS:
		if objKick.objChannel.pckNotes[intRow] >= 0:
			pckKicks.append(intRow)
	for arrEntry: Array in objSong.arrOrder:
		if arrEntry[NtSong.Part.DRUMS] != objKick.objPattern:
			continue
		for objPattern: NtPattern in arrEntry:
			if objPattern.fltPump > 0.0:
				objPattern.pckKicks = pckKicks.duplicate()
