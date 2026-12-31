class_name SoundEditor
extends VBoxContainer
## The demo's second screen: the WAVs that a style plays in place of its generated sounds. Pick a type on the left, add WAVs to its list, pick which one
## is active, and press Generate. Until then nothing changes in what is playing. The ambience can also be made and heard by itself, without the tune.

## The style has new sounds: whether any of its instruments changed, and whether its ambience did.
signal generated(resStyle: NtStyle, bolTune: bool, bolAmbience: bool)
## The ambience of this style is about to be heard by itself, so a song of the style has to be on, for its key and for when the tune joins in.
signal listening(resStyle: NtStyle)

const COL_ACTIVE: Color = Color(0.85, 0.55, 1.0)
const COL_GENERATED: Color = Color(1.0, 1.0, 1.0, 0.45)
const COL_CHANGED: Color = Color(1.0, 0.75, 0.3)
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
@onready var nodWithTune: CheckButton = $Middle/Sounds/Listen/WithTune
@onready var nodStop: Button = $Middle/Sounds/Listen/Stop
@onready var nodRows: VBoxContainer = $Middle/Sounds/Scroll/Rows
@onready var nodStatus: Label = $Bottom/Status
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
## Whether the ambience is being listened to, the one that is to take over once it is made, and how NoiseTunes was set before.
var bolListening: bool = false
var resComing: NtAmbience
var dicBefore: Dictionary[String, Variant] = {}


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
	$Bottom/Generate.pressed.connect(_generate)
	$Middle/Sounds/Listen/Make.pressed.connect(_listen)
	nodWithTune.toggled.connect(_bring_tune)
	nodStop.pressed.connect(_stop_listening)
	nodPicker.files_selected.connect(add_files)
	get_window().files_dropped.connect(_drop)


func _process(_fltDelta: float) -> void:
	if not is_visible_in_tree():
		return
	for objSound: SoundFile in dicHear:
		dicHear[objSound].intIcon = PlayerButton.Icon.PAUSE if nodPreview.playing and objSound == objHeard else PlayerButton.Icon.PLAY
	if resComing != null and nodTunes.nodAmbience.is_made(resComing):
		nodTunes.play_ambience(resComing)
		resComing = null
	nodStop.disabled = not bolListening
	nodStatus.text = _status()


## Shows the screen, for this style.
func open(resStyle: NtStyle) -> void:
	nodStyles.clear()
	for resOne: NtStyle in arrStyles:
		nodStyles.add_item(resOne.strName)
	nodStyles.selected = maxi(arrStyles.find(resStyle), 0)
	show()
	_show_style()


## With the tune on, the music goes on in the player.
func close() -> void:
	nodPreview.stop()
	if bolListening and not nodWithTune.button_pressed:
		_stop_listening()
	_end_listening()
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
	if resComing != null:
		return "Making the ambience... The one before plays until it is ready"
	var objChoice: SoundChoice = choice()
	var pckChanged: PackedStringArray = PackedStringArray()
	for intType: int in SoundList.INT_TYPES:
		if objChoice.is_changed(intType):
			pckChanged.append(SoundList.STR_TYPES[intType])
	if not pckChanged.is_empty():
		return "Waiting for Generate: %s" % ", ".join(pckChanged)
	var resMaking: NtAmbience = nodTunes.nodAmbience.resWanted
	if resMaking != null and resMaking == objChoice.resStyle.resAmbience and not nodTunes.nodAmbience.is_made(resMaking):
		return "Making the ambience..."
	return ""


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


# ---------------------------------------------------------------- using it

## Puts all that is picked into the style at once.
func _generate() -> void:
	nodPreview.stop()
	_end_listening()
	strMessage = ""
	var objChoice: SoundChoice = choice()
	var bolTune: bool = false
	var bolAmbience: bool = false
	var pckLost: PackedStringArray = PackedStringArray()
	for intType: int in SoundList.INT_TYPES:
		var strBefore: String = objChoice.pckDone[intType]
		pckLost.append_array(objChoice.apply(intType))
		if objChoice.pckDone[intType] != strBefore:
			bolTune = bolTune or intType != SoundList.INT_AMBIENCE
			bolAmbience = bolAmbience or intType == SoundList.INT_AMBIENCE
	_show_rows()
	generated.emit(objChoice.resStyle, bolTune, bolAmbience)
	if not pckLost.is_empty():
		strMessage = "Left out, as the file cannot be read: %s" % ", ".join(pckLost)
	elif bolAmbience and not nodTunes.bolAmbience:
		strMessage = "The ambience is switched off on the player screen"
	elif bolTune and not nodTunes.bolTune:
		strMessage = "The tune is switched off on the player screen"


# ---------------------------------------------------------------- listening to the ambience

## Makes the ambience from what is picked and plays it here, without the tune unless that is switched on. One that is playing goes on until the new
## one is made. The other types stay as they are.
func _listen() -> void:
	nodPreview.stop()
	strMessage = ""
	var objChoice: SoundChoice = choice()
	var pckLost: PackedStringArray = objChoice.apply(SoundList.INT_AMBIENCE)
	_show_rows()
	if not pckLost.is_empty():
		strMessage = "Left out, as the file cannot be read: %s" % ", ".join(pckLost)
	var resNew: NtAmbience = objChoice.resStyle.resAmbience
	if resNew == null:
		strMessage = "Nothing to hear: pick a WAV first" if pckLost.is_empty() else strMessage
		return
	var resOld: NtAmbience = nodTunes.nodAmbience.resWanted if nodTunes.nodAmbience.is_heard() else null
	if not bolListening:
		bolListening = true
		for strWhat: String in ["bolTune", "bolAmbience", "fltAmbienceLiftDb", "fltAmbienceFade"]:
			dicBefore[strWhat] = nodTunes.get(strWhat)
		nodTunes.bolAmbience = true
		nodTunes.fltAmbienceLiftDb = FLT_LISTEN_DB - nodTunes.fltAmbienceDb
		nodTunes.fltAmbienceFade = FLT_LISTEN_FADE
	nodTunes.bolTune = nodWithTune.button_pressed
	listening.emit(objChoice.resStyle)
	if resComing != null:
		nodTunes.nodAmbience.arrQueue.erase(resComing)
		resComing = null
	if resOld == null or resOld == resNew:
		nodTunes.play_ambience(resNew)
		return
	nodTunes.play_ambience(resOld)
	nodTunes.nodAmbience.prepare(resNew)
	resComing = resNew


## The tune joins in, and the ambience goes down to where it is in a game; or the other way round.
func _bring_tune(bolOn: bool) -> void:
	if bolListening:
		nodTunes.bolTune = bolOn


func _stop_listening() -> void:
	nodTunes.stop()
	_end_listening()
	# It goes as fast as when it is switched off, not as slowly as when the player walks out of an area.
	nodTunes.bolSwitched = true


## Puts NoiseTunes back as it was set. The ambience is the style's own by now.
func _end_listening() -> void:
	if not bolListening:
		return
	bolListening = false
	if resComing != null:
		nodTunes.nodAmbience.arrQueue.erase(resComing)
		resComing = null
	for strWhat: String in dicBefore:
		nodTunes.set(strWhat, dicBefore[strWhat])
	nodTunes.play_ambience(null)
