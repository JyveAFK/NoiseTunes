class_name NtChannel
extends RefCounted
## One tracker channel of a pattern: for each row a note, its volume and an effect with its value.

const INT_EMPTY: int = -1
const INT_OFF: int = -2

## The effects, as in ProTracker where it has them.
enum Fx {
	NONE,
	## 0xy: the note, then x and y semitones up, one per tick: a whole chord on one channel.
	ARPEGGIO,
	## 3xx: slides to the row's note in so many ticks, without striking it again.
	SLIDE_TO,
	## 4xy: x is the speed, y the depth.
	VIBRATO,
	## E9x: strikes it again every x ticks.
	RETRIGGER,
	## ECx: cut after x ticks.
	CUT,
}

## An NtPatch or an NtDrumPatch.
var resPatch: Resource
var fltPan: float = 0.0
var fltGain: float = 1.0
## Out of tune by this many semitones.
var fltDetune: float = 0.0
var pckNotes: PackedInt32Array = PackedInt32Array()
var pckVolumes: PackedFloat32Array = PackedFloat32Array()
var pckFx: PackedByteArray = PackedByteArray()
var pckValues: PackedByteArray = PackedByteArray()


func _init(resNewPatch: Resource, intRows: int, fltNewPan: float = 0.0, fltNewGain: float = 1.0) -> void:
	resPatch = resNewPatch
	fltPan = fltNewPan
	fltGain = fltNewGain
	pckNotes.resize(intRows)
	pckNotes.fill(INT_EMPTY)
	pckVolumes.resize(intRows)
	pckFx.resize(intRows)
	pckValues.resize(intRows)


func put(intRow: int, intNote: int, fltVolume: float = 1.0) -> void:
	pckNotes[intRow] = intNote
	pckVolumes[intRow] = fltVolume


func put_fx(intRow: int, intFx: Fx, intValue: int) -> void:
	pckFx[intRow] = intFx
	pckValues[intRow] = intValue


func is_empty() -> bool:
	for intNote: int in pckNotes:
		if intNote >= 0:
			return false
	return true
