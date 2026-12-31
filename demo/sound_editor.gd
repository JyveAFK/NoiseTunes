class_name SoundEditor
extends VBoxContainer
## The demo's second screen: the WAVs that a style plays in place of its generated sounds. Pick a type on the left, add WAVs to its list, pick which one
## is active, and play the tune: until then nothing changes in what is playing. The ambience has controls of its own, to make it and to hear it alone.
## Either the tune plays or the ambience alone, never both.

## The tune is to play a song of this style, and whether any of its instruments changed.
signal tune_wanted(resStyle: NtStyle, bolNew: bool)
## The ambience of this style is about to be heard alone, so a song of the style has to be on, for its key.
signal listening(resStyle: NtStyle)

const COL_ACTIVE: Color = Color(0.85, 0.55, 1.0)
const COL_GENERATED: Color = Color(1.0, 1.0, 1.0, 0.45)
const COL_CHANGED: Color = Color(1.0, 0.75, 0.3)
## What there is of the ambience, and how that is shown.
enum State { NOTHING, GENERATING, GENERATED, CHANGED }
const STR_STATES: Array[String] = ["Nothing", "Generating...", "Generated", "Changed (Play still has the last one)"]
const COL_STATES: Array[Color] = [COL_GENERATED, COL_CHANGED, COL_ACTIVE, COL_CHANGED]
const FLT_PREVIEW_DB: float = -10.0
## How loud an ambience is while it is heard by itself (0 is as loud as a tune), and how long one takes to fade into the next, seconds.
const FLT_LISTEN_DB: float = -3.0
const FLT_LISTEN_FADE: float = 2.5

@onready var nodStyles: OptionButton = $Top/Style
@onready var nodTypes: VBoxContainer = $Middle/Types
@onready var nodTitle: Label = $Middle/Sounds/Head/Title
@onready var nodClear: Button = $Middle/Sounds/Head/Clear
@onready var nodHint: Label = $Middle/Sounds/Hint
@onready var nodListen: HBoxContainer = $Middle/Sounds/Listen
@onready var nodPlay: Button = $Middle/Sounds/Listen/Play
@onready var nodState: Label = $Middle/Sounds/Listen/State
@onready var nodInclude: CheckBox = $Top/Include
@onready var nodStop: Button = $Middle/Sounds/Listen/Stop
@onready var nodRows: VBoxContainer = $Middle/Sounds/Scroll/Rows
@onready var nodStatus: Label = $Status
@onready var nodPicker: FileDialog = $Picker
@onready var nodPreview: AudioStreamPlayer = $Preview

var nodTunes: NoiseTunes
## The styles in the menu, the demo's own array.
var arrStyles: Array[NtStyle] = []
var objList: SoundList
var dicChoices: Dictionary[NtStyle, SoundChoice] = {}
var intShown: int = 0
## By type: the label with what is active.
var arrActive: Array[Label] = []
## The sound that was last played by itself, and the buttons that do so.
var objHeard: SoundFile
var dicHear: Dictionary[SoundFile, PlayerButton] = {}
var strMessage: String = ""
## Whose ambience is being heard alone, or null, and how NoiseTunes was set before.
var objListening: SoundChoice
var dicBefore: Dictionary[String, Variant] = {}
## An ambience that goes on until the one that takes its place is made.
var resHeld: NtAmbience


func _ready() -> void:
	if objList == null:
		objList = SoundList.new()
	nodPreview.volume_db = FLT_PREVIEW_DB
	var objGroup: ButtonGroup = ButtonGroup.new()
	for intType: int in SoundList.INT_TYPES:
		_add_type(intType, objGroup)
	nodStyles.item_selected.connect(func(_intIndex: int) -> void: _show_style())
	$Middle/Sounds/Head/Load.pressed.connect(nodPicker.popup_centered_ratio.bind(0.7))
	nodClear.pressed.connect(_clear)
	$Middle/Sounds/Listen/Make.pressed.connect(_generate)
	nodPlay.pressed.connect(_listen)
	nodInclude.toggled.connect(_include)
	nodStop.pressed.connect(_stop_listening)
	nodPicker.files_selected.connect(add_files)
	get_window().files_dropped.connect(_drop)


func _process(_fltDelta: float) -> void:
	# Also while the player's screen is shown: the ambience may still be in the making.
	_collect()
	if not is_visible_in_tree():
		return
	for objSound: SoundFile in dicHear:
		dicHear[objSound].intIcon = PlayerButton.Icon.PAUSE if nodPreview.playing and objSound == objHeard else PlayerButton.Icon.PLAY
	var intState: State = _state()
	nodState.text = STR_STATES[intState]
	nodState.modulate = COL_STATES[intState]
	nodPlay.disabled = choice().objMade == null
	nodStop.disabled = objListening == null
	nodStatus.text = _status()


## Shows the screen, for this style.
func open(resStyle: NtStyle) -> void:
	nodStyles.clear()
	for resOne: NtStyle in arrStyles:
		nodStyles.add_item(resOne.strName)
	nodStyles.selected = maxi(arrStyles.find(resStyle), 0)
	nodInclude.set_pressed_no_signal(nodTunes.bolAmbience)
	show()
	_show_style()


## The tune goes on in the player, the ambience by itself does not.
func close() -> void:
	nodPreview.stop()
	_stop_listening()
	hide()


## What is picked for the style in the menu.
func choice() -> SoundChoice:
	return _choice_of(arrStyles[nodStyles.selected])


func _choice_of(resStyle: NtStyle) -> SoundChoice:
	if not dicChoices.has(resStyle):
		dicChoices[resStyle] = SoundChoice.new(resStyle, _generated_ambience(resStyle))
	return dicChoices[resStyle]


## A style that was saved with WAVs in its ambience goes back to the ambience of the style it was made from.
func _generated_ambience(resStyle: NtStyle) -> NtAmbience:
	if SoundChoice.wav_layers(resStyle.resAmbience).is_empty():
		return resStyle.resAmbience
	for resOne: NtStyle in arrStyles:
		if resOne != resStyle and resOne.strName == resStyle.strTunesOf:
			return _choice_of(resOne).resGenerated
	return null


# ---------------------------------------------------------------- showing it

func _add_type(intType: int, objGroup: ButtonGroup) -> void:
	var nodType: Button = Button.new()
	nodType.text = SoundList.STR_TYPES[intType]
	nodType.alignment = HORIZONTAL_ALIGNMENT_LEFT
	nodType.toggle_mode = true
	nodType.button_group = objGroup
	nodType.button_pressed = intType == intShown
	nodType.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodType.pressed.connect(show_type.bind(intType))
	if intType == NtStyle.Slot.BELL:
		nodType.tooltip_text = "Plays the tune in the middle 8"
	elif intType == SoundList.INT_AMBIENCE:
		nodType.tooltip_text = "The slow, stretched sound under the tune"
	var nodActive: Label = Label.new()
	nodActive.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nodActive.offset_left = 100.0
	nodActive.offset_right = -10.0
	nodActive.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	nodActive.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nodActive.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nodActive.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodType.add_child(nodActive)
	nodTypes.add_child(nodType)
	arrActive.append(nodActive)


func show_type(intType: int) -> void:
	intShown = intType
	strMessage = ""
	_show_rows()


func _show_style() -> void:
	strMessage = ""
	_show_rows()


## The WAVs of the type that is shown.
func _show_rows() -> void:
	var bolAmbience: bool = intShown == SoundList.INT_AMBIENCE
	nodTitle.text = SoundList.STR_TYPES[intShown]
	nodHint.text = "Pick one or more, and how far each is stretched. " if bolAmbience else "Pick the one to play. "
	nodHint.text += "Add WAVs with the button, or drop them here."
	nodListen.visible = bolAmbience
	dicHear.clear()
	for nodOld: Node in nodRows.get_children():
		nodRows.remove_child(nodOld)
		nodOld.queue_free()
	var objGroup: ButtonGroup = null if bolAmbience else ButtonGroup.new()
	for objSound: SoundFile in choice().arrOwn[intShown] + objList.arrLists[intShown]:
		nodRows.add_child(_row(objSound, objGroup))
	_show_active()


func _show_active() -> void:
	var objChoice: SoundChoice = choice()
	for intType: int in SoundList.INT_TYPES:
		var pckNames: PackedStringArray = PackedStringArray()
		for objSound: SoundFile in objChoice.arrPicked[intType]:
			pckNames.append(objSound.strName)
		arrActive[intType].text = ", ".join(pckNames)
		if pckNames.is_empty():
			arrActive[intType].text = "none" if intType == SoundList.INT_AMBIENCE and objChoice.resGenerated == null else "generated"
		var colPlain: Color = COL_GENERATED if pckNames.is_empty() else COL_ACTIVE
		arrActive[intType].modulate = COL_CHANGED if objChoice.is_changed(intType) else colPlain
	nodClear.disabled = objChoice.arrPicked[intShown].is_empty()


func _row(objSound: SoundFile, objGroup: ButtonGroup) -> HBoxContainer:
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 10)
	var bolHeld: bool = objSound.strPath.is_empty()
	var bolThere: bool = objSound.is_there()
	var nodPick: CheckBox = CheckBox.new()
	nodPick.text = objSound.strName
	if bolHeld:
		nodPick.text += "  (saved in the style)"
	elif not bolThere:
		nodPick.text += "  (not found)"
	nodPick.tooltip_text = objSound.strPath
	nodPick.button_group = objGroup
	nodPick.set_pressed_no_signal(choice().is_picked(intShown, objSound))
	nodPick.disabled = not bolThere
	nodPick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodPick.clip_text = true
	nodPick.toggled.connect(_pick.bind(objSound))
	nodRow.add_child(nodPick)
	var nodHear: PlayerButton = PlayerButton.new()
	nodHear.custom_minimum_size = Vector2(40.0, 32.0)
	nodHear.tooltip_text = "Hear it by itself"
	nodHear.disabled = not bolThere
	nodHear.pressed.connect(_hear.bind(objSound))
	nodRow.add_child(nodHear)
	dicHear[objSound] = nodHear
	if intShown == SoundList.INT_AMBIENCE:
		nodRow.add_child(_stretch_box(objSound))
	var nodRate: OptionButton = OptionButton.new()
	for strRate: String in SoundFile.STR_RATES:
		nodRate.add_item(strRate)
	nodRate.selected = maxi(SoundFile.INT_RATES.find(objSound.intRate), 0)
	nodRate.item_selected.connect(_set_rate.bind(objSound))
	nodRow.add_child(nodRate)
	var nodRemove: Button = Button.new()
	nodRemove.text = "Remove"
	nodRemove.tooltip_text = "Takes it off this list. The file itself stays where it is."
	nodRemove.disabled = bolHeld
	nodRemove.pressed.connect(_remove.bind(objSound))
	nodRow.add_child(nodRemove)
	return nodRow


func _stretch_box(objSound: SoundFile) -> SpinBox:
	var nodStretch: SpinBox = SpinBox.new()
	nodStretch.min_value = 1.0
	nodStretch.max_value = 200.0
	nodStretch.prefix = "Stretch"
	nodStretch.suffix = "x"
	nodStretch.custom_minimum_size = Vector2(150.0, 0.0)
	nodStretch.set_value_no_signal(objSound.fltStretch)
	nodStretch.value_changed.connect(_set_stretch.bind(objSound))
	return nodStretch


func _status() -> String:
	if not strMessage.is_empty():
		return strMessage
	var objChoice: SoundChoice = choice()
	var pckChanged: PackedStringArray = PackedStringArray()
	for intType: int in SoundList.INT_TYPES:
		if objChoice.is_changed(intType) and (intType != SoundList.INT_AMBIENCE or nodInclude.button_pressed):
			pckChanged.append(SoundList.STR_TYPES[intType])
	if pckChanged.is_empty():
		return ""
	return "%s to hear in the tune: %s" % ["Pause and play again" if is_tune_playing() else "Press play at the top", ", ".join(pckChanged)]


# ---------------------------------------------------------------- the list

func _drop(pckPaths: PackedStringArray) -> void:
	if is_visible_in_tree():
		add_files(pckPaths)


## Puts files on the list of the type that is shown.
func add_files(pckPaths: PackedStringArray) -> void:
	var intAdded: int = 0
	var pckBad: PackedStringArray = PackedStringArray()
	for strPath: String in pckPaths:
		if objList.has(intShown, strPath):
			continue
		var objNew: SoundFile = SoundFile.from_path(strPath)
		if strPath.get_extension().to_lower() != "wav" or objNew.wav() == null:
			pckBad.append(objNew.strName)
			continue
		objList.add(intShown, objNew)
		intAdded += 1
	_show_rows()
	strMessage = "%d added to %s" % [intAdded, SoundList.STR_TYPES[intShown]] if intAdded > 0 else "Already on the list"
	if not pckBad.is_empty():
		strMessage = "Cannot be read as a WAV: %s" % ", ".join(pckBad)


func _remove(objSound: SoundFile) -> void:
	strMessage = ""
	if objSound == objHeard:
		nodPreview.stop()
	for resStyle: NtStyle in dicChoices:
		dicChoices[resStyle].pick(intShown, objSound, false)
	objList.remove(intShown, objSound)
	_show_rows()


func _pick(bolOn: bool, objSound: SoundFile) -> void:
	strMessage = ""
	choice().pick(intShown, objSound, bolOn)
	_show_active()


func _clear() -> void:
	strMessage = ""
	choice().clear(intShown)
	_show_rows()


func _set_rate(intIndex: int, objSound: SoundFile) -> void:
	strMessage = ""
	objSound.intRate = SoundFile.INT_RATES[intIndex]
	objList.intLastRate = objSound.intRate
	objList.save()
	_show_active()


func _set_stretch(fltValue: float, objSound: SoundFile) -> void:
	strMessage = ""
	objSound.fltStretch = fltValue
	objList.save()
	_show_active()


## Plays it by itself, or stops it.
func _hear(objSound: SoundFile) -> void:
	var bolStop: bool = nodPreview.playing and objHeard == objSound
	nodPreview.stop()
	if bolStop:
		return
	objHeard = objSound
	nodPreview.stream = objSound.preview()
	if nodPreview.stream == null:
		strMessage = "Cannot be read as a WAV: %s" % objSound.strName
		return
	nodPreview.play()


# ---------------------------------------------------------------- the tune

func is_listening() -> bool:
	return objListening != null


## Whether the tune is on and not paused.
func is_tune_playing() -> bool:
	return nodTunes.bolOn and nodTunes.bolTune and not nodTunes.bolPaused and objListening == null


## Puts all that is picked into the style, and has it play. The ambience is left as it is if it is not to be heard.
func play_tune() -> void:
	nodPreview.stop()
	_end_listening()
	strMessage = ""
	var objChoice: SoundChoice = choice()
	var bolNew: bool = false
	var pckLost: PackedStringArray = PackedStringArray()
	for intType: int in SoundList.INT_AMBIENCE:
		var strBefore: String = objChoice.pckDone[intType]
		pckLost.append_array(objChoice.apply(intType))
		bolNew = bolNew or objChoice.pckDone[intType] != strBefore
	if nodInclude.button_pressed:
		pckLost.append_array(_make_ambience(objChoice))
	_show_rows()
	_tell_lost(pckLost)
	tune_wanted.emit(objChoice.resStyle, bolNew)
	_steer()


## The same switch as the player's own.
func _include(bolOn: bool) -> void:
	strMessage = ""
	if objListening != null:
		dicBefore["bolAmbience"] = bolOn
	else:
		nodTunes.bolAmbience = bolOn


func _tell_lost(pckLost: PackedStringArray) -> void:
	if not pckLost.is_empty():
		strMessage = "Left out, as the file cannot be read: %s" % ", ".join(pckLost)


# ---------------------------------------------------------------- the ambience alone

## Makes the ambience from what is picked, and does not play it. One that is playing goes on until the new one is made, and then fades into it.
func _generate() -> void:
	strMessage = ""
	var objChoice: SoundChoice = choice()
	var pckLost: PackedStringArray = _make_ambience(objChoice)
	_show_rows()
	_tell_lost(pckLost)
	if objChoice.resStyle.resAmbience == null:
		if objListening == objChoice:
			_stop_listening()
		if pckLost.is_empty():
			strMessage = "Pick a WAV first: this style has no ambience of its own"
	_steer()


func _make_ambience(objChoice: SoundChoice) -> PackedStringArray:
	var nodMaker: NtAmbiencePlayer = nodTunes.nodAmbience
	var resBefore: NtAmbience = objChoice.resStyle.resAmbience
	var pckLost: PackedStringArray = objChoice.apply(SoundList.INT_AMBIENCE)
	var resNow: NtAmbience = objChoice.resStyle.resAmbience
	if resNow != resBefore:
		nodMaker.arrQueue.erase(resBefore)
	if resNow == null:
		objChoice.objMade = null
	else:
		_give_back(objChoice)
		nodMaker.prepare(resNow)
	return pckLost


## NoiseTunes only keeps the last few: puts one that was let go of back, rather than have it made again.
func _give_back(objChoice: SoundChoice) -> void:
	if objChoice.objMade != null and not nodTunes.nodAmbience.is_made(objChoice.objMade.resAmbience):
		nodTunes.nodAmbience.dicMade[objChoice.objMade.resAmbience] = objChoice.objMade


## Takes note of what has been made.
func _collect() -> void:
	for resStyle: NtStyle in dicChoices:
		var resNow: NtAmbience = resStyle.resAmbience
		if resNow != null and nodTunes.nodAmbience.is_made(resNow):
			dicChoices[resStyle].objMade = nodTunes.nodAmbience.dicMade[resNow]
	_steer()


func _state() -> State:
	var objChoice: SoundChoice = choice()
	var resNow: NtAmbience = objChoice.resStyle.resAmbience
	var nodMaker: NtAmbiencePlayer = nodTunes.nodAmbience
	var bolMade: bool = objChoice.objMade != null and objChoice.objMade.resAmbience == resNow
	if resNow != null and not bolMade:
		if nodMaker.resWanted == resNow or nodMaker.arrQueue.has(resNow) or (nodMaker.objJob != null and nodMaker.objJob.resAmbience == resNow):
			return State.GENERATING
	if objChoice.objMade == null:
		return State.NOTHING
	return State.CHANGED if objChoice.is_changed(SoundList.INT_AMBIENCE) or not bolMade else State.GENERATED


## Keeps the last one that was made playing until the next is ready. One that was picked on the player's screen is left alone.
func _steer() -> void:
	if nodTunes.resOwnAmbience != null and nodTunes.resOwnAmbience != resHeld:
		resHeld = null
		return
	var objChoice: SoundChoice = objListening
	if objChoice == null and nodTunes.objSong != null:
		objChoice = dicChoices.get(nodTunes.objSong.resStyle)
	resHeld = null
	if objChoice != null and objChoice.objMade != null and (objListening != null or objChoice.objMade.resAmbience != objChoice.resStyle.resAmbience):
		_give_back(objChoice)
		resHeld = objChoice.objMade.resAmbience
	nodTunes.play_ambience(resHeld)


## Plays the last one that was made, without the tune.
func _listen() -> void:
	nodPreview.stop()
	strMessage = ""
	if choice().objMade == null:
		return
	if objListening == null:
		for strWhat: String in ["bolTune", "bolAmbience", "fltAmbienceLiftDb", "fltAmbienceFade"]:
			dicBefore[strWhat] = nodTunes.get(strWhat)
		nodTunes.bolTune = false
		nodTunes.bolAmbience = true
		nodTunes.fltAmbienceLiftDb = FLT_LISTEN_DB - nodTunes.fltAmbienceDb
		nodTunes.fltAmbienceFade = FLT_LISTEN_FADE
	objListening = choice()
	listening.emit(objListening.resStyle)
	_steer()


func _stop_listening() -> void:
	if objListening == null:
		return
	nodTunes.stop()
	_end_listening()
	# It goes as fast as when it is switched off, not as slowly as when the player walks out of an area.
	nodTunes.bolSwitched = true


## Puts NoiseTunes back as it was set.
func _end_listening() -> void:
	if objListening == null:
		return
	objListening = null
	for strWhat: String in dicBefore:
		nodTunes.set(strWhat, dicBefore[strWhat])
	_steer()
