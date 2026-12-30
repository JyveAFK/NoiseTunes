class_name NtSong
extends RefCounted
## A composed song: patterns for each part, and the order they play in.

enum Part { DRUMS, BASS, PAD, ARP, LEAD }
const INT_PARTS: int = 5
const STR_PARTS: Array[String] = ["Drums", "Bass", "Pad", "Arp", "Lead"]

var strTitle: String = ""
var strKey: String = ""
## The key, as a note in the bass's octave.
var intRoot: int = 38
var intSeed: int = 0
var resStyle: NtStyle
var fltBpm: float = 100.0
## One entry per four bars: a pattern for each Part, or null where it rests.
var arrOrder: Array[Array] = []
## What each entry is: "Intro", "Verse", ...
var arrSections: Array[String] = []


func seconds() -> float:
	return float(arrOrder.size()) * float(NtPattern.INT_ROWS) * 15.0 / fltBpm


## Where a row starts, in frames. The off-beat rows come late by the style's swing.
func row_frame(intRow: int, fltRate: float) -> int:
	var fltLong: float = fltRate * 15.0 / fltBpm
	return roundi((float(intRow) + (resStyle.fltSwing if intRow % 2 == 1 else 0.0)) * fltLong)
