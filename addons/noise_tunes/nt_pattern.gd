class_name NtPattern
extends RefCounted
## Four bars (64 rows, as in a MOD) of one part of a song.

const INT_ROWS: int = 64
const INT_TICKS: int = 6

## Its name on the tracker's screen.
var strName: String = ""
var arrChannels: Array[NtChannel] = []
## Rows where the kick makes this part duck, and how far (0 is not at all).
var pckKicks: PackedInt32Array = PackedInt32Array()
var fltPump: float = 0.0
## Finished sound, once NtRenderJob has been over it: the pattern, and what rings on after it.
var pckSound: PackedVector2Array = PackedVector2Array()
var pckTail: PackedVector2Array = PackedVector2Array()
var bolReady: bool = false
