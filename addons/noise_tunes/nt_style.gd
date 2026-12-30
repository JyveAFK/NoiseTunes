class_name NtStyle
extends Resource
## A kind of music: its tempo, scales, chords, instruments and rhythms. NtComposer makes songs from it.
## The ones that come with it are in styles/; open one in the inspector to change it, or copy it for a new one.
##
## Rhythms are written as in a tracker, one character for each of a bar's 16 steps.

@export var strName: String = ""
## Slowest and fastest tempo, beats a minute.
@export var vc2Bpm: Vector2 = Vector2(95.0, 110.0)
## How late the off-beat steps come, as a share of a step.
@export_range(0.0, 0.4) var fltSwing: float = 0.0
## What is played when, four bars a line: a name, a kind of passage (V verse, C chorus, B bridge), and the parts:
## d drums, b bass, p pad, a arp, l lead, h lead with a second voice.
@export var strForm: PackedStringArray = PackedStringArray()

@export_group("Harmony")
## Semitones above the key, seven to a scale; one is picked for each song.
@export var strScales: PackedStringArray = PackedStringArray(["0 2 3 5 7 8 10"])
## Chords as steps of the scale, 0 is the home chord; one each bar, or as many bars as fit in four.
@export var strVerseChords: PackedStringArray = PackedStringArray(["0 5 2 6"])
@export var strChorusChords: PackedStringArray = PackedStringArray(["5 6 0 0"])
@export var strBridgeChords: PackedStringArray = PackedStringArray(["3 0 5 4"])
## Four notes to a chord, not three.
@export var bolSevenths: bool = false
## The chord on the fifth step gets a major third, which pulls harder towards home.
@export var bolLeadingNote: bool = false

@export_group("Instruments")
## One of each is picked for each song.
@export var arrBass: Array[NtPatch] = []
@export var arrPad: Array[NtPatch] = []
@export var arrArp: Array[NtPatch] = []
@export var arrLead: Array[NtPatch] = []
## Plays the lead in the bridge.
@export var arrBell: Array[NtPatch] = []
@export var resKick: NtDrumPatch
@export var resSnare: NtDrumPatch
@export var resHat: NtDrumPatch
@export var resOpenHat: NtDrumPatch
@export var resClap: NtDrumPatch
@export var resTom: NtDrumPatch
@export var resCrash: NtDrumPatch

@export_group("Rhythms")
## Kick | snare | hat | open hat | clap | tom. X is loud, x normal, o soft, a dot nothing.
@export var strVerseDrums: PackedStringArray = PackedStringArray()
@export var strChorusDrums: PackedStringArray = PackedStringArray()
## r root, R root an octave up, 5 fifth, 3 third, 7 seventh, n a step towards the next chord, - held, a dot nothing.
@export var strVerseBass: PackedStringArray = PackedStringArray()
@export var strChorusBass: PackedStringArray = PackedStringArray()
## 0 is the lowest note of the chord, 1 the next up, and so on to 7.
@export var strVerseArps: PackedStringArray = PackedStringArray()
@export var strChorusArps: PackedStringArray = PackedStringArray()
## x strikes the chord, - holds it.
@export var strPadRhythms: PackedStringArray = PackedStringArray(["x---------------"])
## The pad is one channel running through the chord's notes too fast to tell apart, as chiptunes do.
@export var bolChipChords: bool = false
## x a note, - held, a dot nothing. The last bar of each phrase uses an ending.
@export var strLeadRhythms: PackedStringArray = PackedStringArray()
@export var strLeadEndings: PackedStringArray = PackedStringArray()

@export_group("Mix")
@export var fltDrumsDb: float = 0.0
@export var fltBassDb: float = 0.0
@export var fltPadDb: float = 0.0
@export var fltArpDb: float = 0.0
@export var fltLeadDb: float = 0.0
## How far the kick pushes the other parts down.
@export_range(0.0, 1.0) var fltPump: float = 0.3
@export_range(0.0, 1.0) var fltReverb: float = 0.3
