class_name SynthEditor
extends VBoxContainer
## The demo's fourth screen: a synth to play with. It takes an instrument (NtPatch) and has a slider for all that makes its sound: the mix of waveforms, the
## filter, the wobble, the mouth and its vowels, and the loudness. Play it on the keys, each change is heard at once. Then put it in the song that is playing,
## or save it as an instrument of its own. The instrument's file never changes: this works on a copy.

## The tune is to play a song of this style, whose instruments have changed.
signal tune_wanted(resStyle: NtStyle, bolNew: bool)

const STR_FOLDER: String = "res://addons/noise_tunes/styles/instruments/"
const COL_HEAD: Color = Color(0.85, 0.55, 1.0)
const COL_WAVE: Color = Color(0.75, 0.4, 1.0)
const COL_DULL: Color = Color(1.0, 1.0, 1.0, 0.55)
## Columns of groups; a group is its name and its sliders: label, property, lowest, highest, step, and how far it is bent towards the low end (1: even).
const ARR_COLUMNS: Array = [
	[["Waveforms", [["Sawtooth", "fltSaw", 0.0, 1.5, 0.01, 1.0], ["Pulse (square)", "fltPulse", 0.0, 1.5, 0.01, 1.0], ["Triangle", "fltTriangle", 0.0, 1.5, 0.01, 1.0],
		["Sine", "fltSine", 0.0, 1.5, 0.01, 1.0], ["Sub, octave down", "fltSub", 0.0, 1.5, 0.01, 1.0], ["Noise", "fltNoise", 0.0, 1.5, 0.01, 1.0]]],
	["Thickness", [["Copies", "intUnison", 1.0, 7.0, 1.0, 1.0], ["Spread, cents", "fltDetune", 0.0, 60.0, 0.5, 1.0], ["Pulse width", "fltPulseWidth", 0.05, 0.95, 0.01, 1.0],
		["Width moves", "fltPulseMove", 0.0, 0.45, 0.01, 1.0], ["... times a second", "fltPulseMoveHz", 0.1, 12.0, 0.1, 1.0]]]],
	[["Filter", [["Opens to, Hz", "fltCutoffHz", 60.0, 12000.0, 1.0, 3.0], ["Whistle", "fltResonance", 0.0, 0.95, 0.01, 1.0], ["Envelope, octaves", "fltFilterEnv", 0.0, 7.0, 0.05, 1.0],
		["Envelope up, s", "fltFilterAttack", 0.001, 7.0, 0.001, 3.0], ["Envelope down, s", "fltFilterDecay", 0.01, 4.0, 0.01, 2.0], ["Distortion", "fltDrive", 0.5, 10.0, 0.1, 1.0]]],
	["Bell (bends the sine)", [["Amount", "fltFmDepth", 0.0, 8.0, 0.05, 1.0], ["Pitch, times", "fltFmRatio", 0.0, 9.0, 0.05, 1.0], ["Fades in, s", "fltFmDecay", 0.02, 3.0, 0.01, 2.0]]]],
	[["Wobble", [["Depth, octaves", "fltWobble", 0.0, 8.0, 0.1, 1.0], ["Swings a beat", "fltWobbleSpeed", 0.125, 8.0, 0.125, 1.0], ["Opens to, Hz", "fltWobbleHz", 200.0, 12000.0, 1.0, 2.0],
		["Whistle", "fltWobbleResonance", 0.0, 0.95, 0.01, 1.0]]],
	["Mouth", [["How much", "fltMouth", 0.0, 1.0, 0.01, 1.0], ["Throat (1.2: elf)", "fltThroat", 0.5, 2.0, 0.01, 1.0], ["Bite (growl)", "fltBite", 0.0, 5.0, 0.05, 1.0]]]],
	[["Loudness", [["Volume", "fltGain", 0.0, 1.0, 0.01, 1.0], ["Comes in, s", "fltAttack", 0.001, 4.0, 0.001, 3.0], ["Dies down, s", "fltDecay", 0.02, 6.0, 0.01, 2.0],
		["To this level", "fltSustain", 0.0, 1.0, 0.01, 1.0], ["Lets go, s", "fltRelease", 0.005, 3.0, 0.005, 2.0], ["Length, s", "fltSeconds", 0.1, 8.0, 0.05, 2.0]]],
	["Old hardware", [["Bits (0: clean)", "intBits", 0.0, 12.0, 1.0, 1.0], ["Sample rate", "fltRate", 0.2, 1.0, 0.01, 1.0]]]]]
## The keyboard, as in the note editor: semitones above the octave's C.
const DIC_KEYS: Dictionary[Key, int] = {KEY_Z: 0, KEY_S: 1, KEY_X: 2, KEY_D: 3, KEY_C: 4, KEY_V: 5, KEY_G: 6, KEY_B: 7, KEY_H: 8, KEY_N: 9, KEY_J: 10, KEY_M: 11,
	KEY_Q: 12, KEY_2: 13, KEY_W: 14, KEY_3: 15, KEY_E: 16, KEY_R: 17, KEY_5: 18, KEY_T: 19, KEY_6: 20, KEY_Y: 21, KEY_7: 22, KEY_U: 23}
const PCK_BLACK: PackedInt32Array = [1, 3, 6, 8, 10]
## Where in a style it can go: the name and the style's property.
const DIC_PLACES: Dictionary[String, String] = {"Bass": "arrBass", "Bass of the drop": "arrDropBass", "Pad": "arrPad", "Arp": "arrArp", "Lead": "arrLead", "Lead of the bridge": "arrBell"}
## It waits this long after a slider moved, so that it doesn't play at every step of it, seconds.
const FLT_SETTLES: float = 0.2
## An instrument by itself is louder than in a song.
const FLT_LOUDER: float = 1.5
const INT_OCTAVES: int = 2

var nodTunes: NoiseTunes
var resPatch: NtPatch = NtPatch.new()
## The file it was taken from, by its place in the menu.
var strFiles: PackedStringArray = PackedStringArray()
var dicSliders: Dictionary[String, HSlider] = {}
var dicValues: Dictionary[String, Label] = {}
## By style and property, the instruments it had before this screen changed them.
var dicBefore: Dictionary[NtStyle, Dictionary] = {}
var nodInstruments: OptionButton
var nodVowels: LineEdit
var nodTalk: OptionButton
var nodLoop: CheckBox
var nodEach: CheckBox
var nodOctave: SpinBox
var nodPlace: OptionButton
var nodName: LineEdit
var nodStatus: Label
var nodWave: Control
var nodPreview: NotePreview
var arrNotes: Array[Button] = []
var intLast: int = 36
var fltWait: float = -1.0
var bolFilling: bool = false


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	nodPreview = NotePreview.new()
	nodPreview.fltFrameMs = 25.0
	nodPreview.intHeld = 16
	nodPreview.intLength = 24
	add_child(nodPreview)
	nodPreview.made.connect(func() -> void: nodWave.queue_redraw())
	_make_top()
	_make_sliders()
	_make_wave()
	_make_keys()
	_make_bottom()
	_list()


func _row(nodInto: Node = self) -> HBoxContainer:
	var nodOut: HBoxContainer = HBoxContainer.new()
	nodOut.add_theme_constant_override("separation", 12)
	nodInto.add_child(nodOut)
	return nodOut


static func _label(nodInto: Node, strText: String, colText: Color = Color.WHITE) -> Label:
	var nodOut: Label = Label.new()
	nodOut.text = strText
	nodOut.modulate = colText
	nodInto.add_child(nodOut)
	return nodOut


static func _button(nodInto: Node, strText: String, strTip: String, cbDo: Callable) -> Button:
	var nodOut: Button = Button.new()
	nodOut.text = strText
	nodOut.tooltip_text = strTip
	nodOut.pressed.connect(cbDo)
	nodInto.add_child(nodOut)
	return nodOut


func _make_top() -> void:
	var nodTop: HBoxContainer = _row()
	_label(nodTop, "Start from")
	nodInstruments = OptionButton.new()
	nodInstruments.custom_minimum_size.x = 220.0
	nodInstruments.item_selected.connect(func(_intIndex: int) -> void: _take())
	nodTop.add_child(nodInstruments)
	_button(nodTop, "Reset", "Back to how the instrument was", _take)
	_button(nodTop, "Plain sawtooth", "Everything off but one sawtooth, to build a sound from nothing", func() -> void: _use(NtPatch.new()))
	nodEach = CheckBox.new()
	nodEach.text = "Hear each change"
	nodEach.button_pressed = true
	nodTop.add_child(nodEach)
	nodLoop = CheckBox.new()
	nodLoop.text = "Holds its note"
	nodLoop.tooltip_text = "Goes on for as long as the note is held. Off: it stops at its length"
	nodLoop.toggled.connect(func(bolOn: bool) -> void: _change("bolLoop", bolOn))
	nodTop.add_child(nodLoop)


func _make_wave() -> void:
	nodWave = Control.new()
	nodWave.custom_minimum_size.y = 40.0
	nodWave.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodWave.clip_contents = true
	nodWave.tooltip_text = "The last note you heard, from start to end"
	nodWave.draw.connect(_draw_wave)
	add_child(nodWave)


func _make_sliders() -> void:
	var nodColumns: HBoxContainer = _row()
	nodColumns.add_theme_constant_override("separation", 26)
	for arrColumn: Array in ARR_COLUMNS:
		var nodColumn: VBoxContainer = VBoxContainer.new()
		nodColumn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nodColumn.add_theme_constant_override("separation", 5)
		nodColumns.add_child(nodColumn)
		for arrGroup: Array in arrColumn:
			_label(nodColumn, arrGroup[0], COL_HEAD)
			for arrOne: Array in arrGroup[1]:
				_add_slider(nodColumn, arrOne)
			if arrGroup[0] == "Mouth":
				_add_vowels(nodColumn)


func _add_slider(nodInto: Node, arrOf: Array) -> void:
	var strProperty: String = arrOf[1]
	var nodRow: HBoxContainer = _row(nodInto)
	var nodText: Label = _label(nodRow, arrOf[0])
	nodText.custom_minimum_size.x = 128.0
	nodText.add_theme_font_size_override("font_size", 14)
	# The slider runs from 0 to 1, bent, as the ear hears twice as much as one step.
	var nodSlider: HSlider = HSlider.new()
	nodSlider.max_value = 1.0
	nodSlider.step = 0.001
	nodSlider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodSlider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nodSlider.value_changed.connect(func(fltAt: float) -> void: _change(strProperty, snappedf(lerpf(arrOf[2], arrOf[3], pow(fltAt, arrOf[5])), arrOf[4])))
	nodSlider.set_meta("of", arrOf)
	nodRow.add_child(nodSlider)
	dicSliders[strProperty] = nodSlider
	var nodValue: Label = _label(nodRow, "", COL_DULL)
	nodValue.custom_minimum_size.x = 46.0
	nodValue.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	nodValue.add_theme_font_size_override("font_size", 14)
	dicValues[strProperty] = nodValue


func _add_vowels(nodInto: Node) -> void:
	var nodRow: HBoxContainer = _row(nodInto)
	nodRow.add_theme_constant_override("separation", 4)
	_label(nodRow, "Vowels")
	nodVowels = LineEdit.new()
	nodVowels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodVowels.tooltip_text = "One or more of a, e, i, o and u, in the order it says them"
	nodVowels.text_changed.connect(func(strText: String) -> void: _change("strVowels", strText))
	nodVowels.text_submitted.connect(func(_strText: String) -> void: nodVowels.release_focus())
	nodRow.add_child(nodVowels)
	for strVowel: String in NtMotion.DIC_VOWELS:
		_button(nodRow, strVowel, "Says only \"%s\"" % strVowel, _say.bind(strVowel))
	nodTalk = OptionButton.new()
	nodTalk.add_item("All of them in each swing")
	nodTalk.add_item("The next one with each note")
	nodTalk.item_selected.connect(func(intIndex: int) -> void: _change("enmTalk", intIndex))
	nodInto.add_child(nodTalk)


func _say(strVowel: String) -> void:
	nodVowels.text = strVowel
	if resPatch.fltMouth <= 0.0:
		resPatch.fltMouth = 0.9
	_change("strVowels", strVowel)
	_fill()


func _make_keys() -> void:
	var nodRow: HBoxContainer = _row()
	_label(nodRow, "Octave")
	nodOctave = SpinBox.new()
	nodOctave.min_value = 1
	nodOctave.max_value = 6
	nodOctave.value = 2
	nodRow.add_child(nodOctave)
	nodOctave.get_line_edit().focus_mode = Control.FOCUS_CLICK
	var nodKeys: HBoxContainer = _row(nodRow)
	nodKeys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodKeys.add_theme_constant_override("separation", 2)
	for intKey: int in INT_OCTAVES * 12:
		var nodKey: Button = Button.new()
		var bolBlack: bool = PCK_BLACK.has(intKey % 12)
		nodKey.text = OS.get_keycode_string(DIC_KEYS.find_key(intKey))
		nodKey.focus_mode = Control.FOCUS_NONE
		nodKey.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nodKey.custom_minimum_size.y = 54.0
		nodKey.self_modulate = Color(0.75, 0.65, 1.0) if bolBlack else Color(1.7, 1.65, 1.9)
		nodKey.tooltip_text = NtComposer.STR_KEYS[intKey % 12]
		nodKey.button_down.connect(_strike_key.bind(intKey))
		nodKeys.add_child(nodKey)
		arrNotes.append(nodKey)


func _make_bottom() -> void:
	var nodRow: HBoxContainer = _row()
	_label(nodRow, "In the song, as its")
	nodPlace = OptionButton.new()
	for strPlace: String in DIC_PLACES:
		nodPlace.add_item(strPlace)
	nodRow.add_child(nodPlace)
	_button(nodRow, "Put it in", "The song that is playing goes on with this sound. \"Save as style\" in the player keeps it", _put_in)
	_button(nodRow, "Take it out", "The style has its own instrument again", _take_out)
	nodName = LineEdit.new()
	nodName.placeholder_text = "Name of a new instrument"
	nodName.custom_minimum_size.x = 210.0
	nodRow.add_child(nodName)
	var nodSave: Button = _button(nodRow, "Save instrument", "Writes it to a new file in styles/instruments/", _save)
	nodStatus = _label(nodRow, "", COL_DULL)
	nodStatus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodStatus.clip_text = true
	if not OS.has_feature("editor"):
		nodSave.disabled = true
		nodName.editable = false
		nodStatus.text = "Saving works when the demo is run from Godot"


## Every instrument there is that has notes; the drums are made in another way.
func _list(strPick: String = "") -> void:
	strFiles.clear()
	nodInstruments.clear()
	for strFile: String in ResourceLoader.list_directory(STR_FOLDER):
		var resOne: NtPatch = load(STR_FOLDER + strFile) as NtPatch if strFile.ends_with(".tres") else null
		if resOne != null:
			strFiles.append(STR_FOLDER + strFile)
			nodInstruments.add_item(resOne.strName)
	nodInstruments.selected = maxi(strFiles.find(strPick if strPick != "" else STR_FOLDER + "bass_talk.tres"), 0)
	_take()


# ---------------------------------------------------------------- the sound

func open() -> void:
	show()


func close() -> void:
	nodPreview.stop()
	hide()


func is_typing() -> bool:
	return nodName.has_focus() or nodVowels.has_focus() or nodOctave.get_line_edit().has_focus()


func _take() -> void:
	_use(load(strFiles[nodInstruments.selected]) as NtPatch)


func _use(resFrom: NtPatch) -> void:
	resPatch = resFrom.duplicate() as NtPatch
	nodPreview.forget()
	_fill()


## Shows what the instrument is like.
func _fill() -> void:
	bolFilling = true
	for strProperty: String in dicSliders:
		var arrOf: Array = dicSliders[strProperty].get_meta("of")
		var fltNow: float = float(resPatch.get(strProperty))
		dicSliders[strProperty].value = pow(clampf(inverse_lerp(arrOf[2], arrOf[3], fltNow), 0.0, 1.0), 1.0 / float(arrOf[5]))
		_show_value(strProperty)
	nodVowels.text = resPatch.strVowels
	nodTalk.selected = resPatch.enmTalk
	nodLoop.button_pressed = resPatch.bolLoop
	bolFilling = false


func _show_value(strProperty: String) -> void:
	var fltNow: float = float(resPatch.get(strProperty))
	dicValues[strProperty].text = str(snappedf(fltNow, 1.0 if fltNow >= 100.0 else (0.1 if fltNow >= 10.0 else (0.01 if fltNow >= 0.1 else 0.001))))


func _change(strProperty: String, varTo: Variant) -> void:
	if bolFilling:
		return
	resPatch.set(strProperty, varTo)
	if dicValues.has(strProperty):
		_show_value(strProperty)
	nodPreview.forget()
	if nodEach.button_pressed:
		fltWait = FLT_SETTLES


func _process(fltDelta: float) -> void:
	if not is_visible_in_tree() or fltWait < 0.0:
		return
	fltWait -= fltDelta
	if fltWait < 0.0:
		_strike(intLast)


func _unhandled_key_input(objEvent: InputEvent) -> void:
	var objKey: InputEventKey = objEvent as InputEventKey
	if not is_visible_in_tree() or not objKey.pressed or objKey.echo or objKey.ctrl_pressed or is_typing() or not DIC_KEYS.has(objKey.physical_keycode):
		return
	_strike_key(DIC_KEYS[objKey.physical_keycode])
	get_viewport().set_input_as_handled()


func _strike_key(intKey: int) -> void:
	_strike((int(nodOctave.value) + 1) * 12 + intKey)


func _strike(intNote: int) -> void:
	intLast = intNote
	fltWait = -1.0
	if nodTunes != null and nodTunes.objSong != null:
		nodPreview.fltBpm = nodTunes.objSong.fltBpm
	nodPreview.strike(NtChannel.new(resPatch, NtPattern.INT_ROWS, 0.0, resPatch.fltGain * FLT_LOUDER), intNote, 1.0)


func _draw_wave() -> void:
	var pckSound: PackedVector2Array = nodPreview.pckLast
	var fltMiddle: float = nodWave.size.y * 0.5
	nodWave.draw_line(Vector2(0.0, fltMiddle), Vector2(nodWave.size.x, fltMiddle), COL_DULL * Color(1, 1, 1, 0.4))
	if pckSound.is_empty():
		return
	var intWide: int = int(nodWave.size.x)
	for intX: int in intWide:
		var fltLoud: float = 0.0
		var intFrom: int = floori(float(intX) * float(pckSound.size()) / float(intWide))
		var intTo: int = floori(float(intX + 1) * float(pckSound.size()) / float(intWide))
		for intAt: int in range(intFrom, intTo, 8):
			fltLoud = maxf(fltLoud, absf(pckSound[intAt].x))
		var fltHigh: float = minf(fltLoud * 1.4, 1.0) * fltMiddle
		nodWave.draw_line(Vector2(intX, fltMiddle - fltHigh), Vector2(intX, fltMiddle + fltHigh + 1.0), COL_WAVE)


# ---------------------------------------------------------------- what to do with it

func _style() -> NtStyle:
	return nodTunes.objSong.resStyle if nodTunes.objSong != null and nodTunes.bolOn and not nodTunes.objSong.bolWritten else null


func _put_in() -> void:
	var resStyle: NtStyle = _style()
	if resStyle == null:
		nodStatus.text = "First play a song of a style"
		return
	var strProperty: String = DIC_PLACES.values()[nodPlace.selected]
	if not dicBefore.has(resStyle):
		dicBefore[resStyle] = {}
	if not dicBefore[resStyle].has(strProperty):
		dicBefore[resStyle][strProperty] = (resStyle.get(strProperty) as Array).duplicate()
	# A copy, as the song is made on another thread while you go on here.
	var arrNew: Array[NtPatch] = [resPatch.duplicate() as NtPatch]
	resStyle.set(strProperty, arrNew)
	tune_wanted.emit(resStyle, true)
	nodStatus.text = "%s plays it from the next four bars on" % resStyle.strName


func _take_out() -> void:
	var resStyle: NtStyle = _style()
	var strProperty: String = DIC_PLACES.values()[nodPlace.selected]
	if resStyle == null or not dicBefore.has(resStyle) or not dicBefore[resStyle].has(strProperty):
		nodStatus.text = "Nothing of yours is there"
		return
	resStyle.set(strProperty, dicBefore[resStyle][strProperty])
	dicBefore[resStyle].erase(strProperty)
	tune_wanted.emit(resStyle, true)
	nodStatus.text = "%s has its own sound there again" % resStyle.strName


func _save() -> void:
	var strName: String = nodName.text.strip_edges()
	var strPath: String = STR_FOLDER + strName.to_snake_case().validate_filename().replace(" ", "_") + ".tres"
	if strName.is_empty() or ResourceLoader.exists(strPath):
		nodStatus.text = "Not saved: give it a name that no instrument has yet"
		return
	var resNew: NtPatch = resPatch.duplicate() as NtPatch
	resNew.strName = strName
	if ResourceSaver.save(resNew, strPath) != OK:
		nodStatus.text = "Not saved: the file could not be written"
		return
	nodName.clear()
	nodName.release_focus()
	_list(strPath)
	nodStatus.text = "Saved as instruments/%s" % strPath.get_file()
