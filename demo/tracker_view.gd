class_name TrackerView
extends Control
## The song as a tracker shows it: the rows of every channel, scrolling past the one being heard.

const STR_NOTES: Array[String] = ["C-", "C#", "D-", "D#", "E-", "F-", "F#", "G-", "G#", "A-", "A#", "B-"]
const COL_PARTS: Array[Color] = [Color(1.0, 0.45, 0.4), Color(1.0, 0.75, 0.3), Color(0.55, 0.6, 1.0), Color(0.35, 0.95, 0.9), Color(1.0, 0.4, 0.85)]
const FLT_LINE: float = 20.0
const FLT_COLUMN: float = 68.0
const FLT_LEFT: float = 44.0
const INT_FONT: int = 14

var nodTunes: NoiseTunes


func _process(_fltDelta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.07))
	if nodTunes == null or not nodTunes.bolPlaying:
		return
	var fntHere: Font = get_theme_default_font()
	var objNow: NoiseTunes.Place = nodTunes.place()
	var intRow: int = objNow.intRow
	var fltMiddle: float = size.y * 0.5
	draw_rect(Rect2(0.0, fltMiddle - FLT_LINE * 0.72, size.x, FLT_LINE), Color(0.35, 0.1, 0.45, 0.7))
	var intLines: int = ceili(fltMiddle / FLT_LINE)
	for intShown: int in range(maxi(intRow - intLines, 0), mini(intRow + intLines, NtPattern.INT_ROWS)):
		var fltY: float = fltMiddle + float(intShown - intRow) * FLT_LINE
		if fltY < FLT_LINE * 2.0:
			continue
		var fltFaint: float = 1.0 if intShown % 4 == 0 else 0.6
		draw_string(fntHere, Vector2(8.0, fltY), "%02d" % intShown, HORIZONTAL_ALIGNMENT_LEFT, -1.0, INT_FONT, Color(0.6, 0.6, 0.75, fltFaint))
	var fltX: float = FLT_LEFT
	for intPart: int in NtSong.INT_PARTS:
		var objPattern: NtPattern = objNow.objSong.arrOrder[objNow.intEntry][intPart]
		if objPattern == null:
			continue
		var colPart: Color = COL_PARTS[intPart]
		draw_string(fntHere, Vector2(fltX, FLT_LINE), "%s %s" % [NtSong.STR_PARTS[intPart], objPattern.strName], HORIZONTAL_ALIGNMENT_LEFT, -1.0, INT_FONT, colPart)
		for objChannel: NtChannel in objPattern.arrChannels:
			if fltX > size.x:
				return
			for intShown: int in range(maxi(intRow - intLines, 0), mini(intRow + intLines, NtPattern.INT_ROWS)):
				var fltY: float = fltMiddle + float(intShown - intRow) * FLT_LINE
				if fltY < FLT_LINE * 2.0:
					continue
				var intNote: int = objChannel.pckNotes[intShown]
				draw_string(fntHere, Vector2(fltX, fltY), cell(objChannel, intShown), HORIZONTAL_ALIGNMENT_LEFT, -1.0, INT_FONT,
					Color(colPart, 1.0 if intNote >= 0 else 0.25))
			fltX += FLT_COLUMN
		fltX += 10.0


## A note, its octave and its effect: "A#4 037".
static func cell(objChannel: NtChannel, intRow: int) -> String:
	var intNote: int = objChannel.pckNotes[intRow]
	var strOut: String = "---"
	if intNote == NtChannel.INT_OFF:
		strOut = "==="
	elif intNote >= 0:
		strOut = "%s%d" % [STR_NOTES[intNote % 12], floori(float(intNote) / 12.0) - 1]
	var intValue: int = objChannel.pckValues[intRow]
	match objChannel.pckFx[intRow]:
		NtChannel.Fx.ARPEGGIO:
			strOut += " 0%02X" % intValue
		NtChannel.Fx.SLIDE_TO:
			strOut += " 3%02X" % intValue
		NtChannel.Fx.VIBRATO:
			strOut += " 4%02X" % intValue
		NtChannel.Fx.RETRIGGER:
			strOut += " E9%X" % intValue
		NtChannel.Fx.CUT:
			strOut += " EC%X" % intValue
	return strOut
