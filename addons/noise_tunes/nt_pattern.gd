class_name NtPattern
extends Resource
## Four bars (64 rows, as in a MOD) of one part of a song.

const INT_ROWS: int = 64
const INT_TICKS: int = 6

## Its name on the tracker's screen.
@export var strName: String = ""
@export var arrChannels: Array[NtChannel] = []
## Rows where the kick makes this part duck, and how far (0 is not at all).
@export var pckKicks: PackedInt32Array = PackedInt32Array()
@export var fltPump: float = 0.0
## Finished sound, once NtRenderJob has been over it: the pattern, and what rings on after it.
var pckSound: PackedVector2Array = PackedVector2Array()
var pckTail: PackedVector2Array = PackedVector2Array()
var bolReady: bool = false


## One of its own, without the finished sound.
func copy() -> NtPattern:
	var objOut: NtPattern = NtPattern.new()
	objOut.strName = strName
	objOut.pckKicks = pckKicks.duplicate()
	objOut.fltPump = fltPump
	for objChannel: NtChannel in arrChannels:
		objOut.arrChannels.append(objChannel.copy())
	return objOut


func is_empty() -> bool:
	for objChannel: NtChannel in arrChannels:
		if not objChannel.is_empty():
			return false
	return true
