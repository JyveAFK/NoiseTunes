extends Control
## Try the music out: pick a style and a song number, pause with the space bar, turn how much is going on up and down, change its mood, and walk
## into another faction's area. Click a block of the song to jump there. The two rows under the tracker set the key and the tempo, save
## them as a new style, and put WAVs in the place of the style's instruments. The bottom row is the ambience under the tune, and the
## tune's breaks.

## By NtStyle.Slot.
const STR_SLOTS: Array[String] = ["Bass", "Pad", "Arp", "Lead", "Bell (the bridge's tune)", "Kick", "Snare", "Hat", "Open hat", "Clap", "Tom", "Crash"]
## What a WAV's sample rate can be set to; 0 is as the file says.
const INT_RATES: Array[int] = [0, 8287, 16574]
const STR_RATES: Array[String] = ["Rate: as the file says", "Rate: 8287 (Amiga)", "Rate: 16574 (Amiga, snappy drums)"]

@onready var nodTunes: NoiseTunes = $NoiseTunes
@onready var nodView: TrackerView = $Column/Tracker
@onready var nodStyles: OptionButton = $Column/Top/Style
@onready var nodSeed: SpinBox = $Column/Top/Seed
@onready var nodTitle: Label = $Column/Player/Title
@onready var nodPause: PlayerButton = $Column/Player/Pause
@onready var nodArea: OptionButton = $Column/Top/Area
@onready var nodAmbiences: OptionButton = $Column/Under/Ambience
@onready var nodAreaBars: SpinBox = $Column/Top/AreaBars
@onready var nodStrip: SongStrip = $Column/Strip
@onready var nodKey: OptionButton = $Column/Shape/Key
@onready var nodAutoBpm: CheckBox = $Column/Shape/AutoBpm
@onready var nodBpm: SpinBox = $Column/Shape/Bpm
@onready var nodNewName: LineEdit = $Column/Shape/NewName
@onready var nodSave: Button = $Column/Shape/Save
@onready var nodSaved: Label = $Column/Shape/Saved
@onready var nodSlots: OptionButton = $Column/Wavs/Slot
@onready var nodRates: OptionButton = $Column/Wavs/Rate
@onready var nodLoaded: Label = $Column/Wavs/Loaded
@onready var nodPicker: FileDialog = $Picker

var arrChoices: Array[NtStyle] = []
var arrAreas: Array[NtStyle] = []
var arrAmbiences: Array[NtAmbience] = []


func _ready() -> void:
	nodView.nodTunes = nodTunes
	nodStrip.nodTunes = nodTunes
	arrAreas = NoiseTunes.faction_styles()
	arrChoices = nodTunes.arrStyles + arrAreas
	nodArea.add_item("Nobody's area")
	for resStyle: NtStyle in arrAreas:
		nodArea.add_item("%s' area" % resStyle.strName)
	nodArea.item_selected.connect(_enter)
	nodAreaBars.value_changed.connect(func(fltValue: float) -> void: nodTunes.intAreaBars = int(fltValue))
	for resStyle: NtStyle in arrChoices:
		nodStyles.add_item(resStyle.strName)
	nodStyles.item_selected.connect(func(_intIndex: int) -> void: _play())
	$Column/Top/Play.pressed.connect(_play)
	$Column/Top/Random.pressed.connect(_random)
	$Column/Top/Stop.pressed.connect(nodTunes.stop)
	for strSlider: String in ["Intensity", "Muffled", "Gloom", "Calm", "Tension"]:
		var nodSlider: HSlider = get_node("Column/Bottom/" + strSlider)
		nodSlider.value_changed.connect(func(fltValue: float) -> void: nodTunes.set("flt" + strSlider, fltValue))
	arrAmbiences = NoiseTunes.all_ambiences()
	nodAmbiences.add_item("The area's own")
	for resOne: NtAmbience in arrAmbiences:
		nodAmbiences.add_item(resOne.strName)
	nodAmbiences.item_selected.connect(_pick_ambience)
	$Column/Under/TuneOn.toggled.connect(_switch.bind("bolTune"))
	$Column/Under/AmbienceOn.toggled.connect(_switch.bind("bolAmbience"))
	$Column/Under/AmbienceDb.value_changed.connect(func(fltValue: float) -> void: nodTunes.fltAmbienceDb = fltValue)
	$Column/Under/AtScreen.toggled.connect(func(bolOn: bool) -> void: nodTunes.bolAtScreen = bolOn)
	$Column/Under/Rest.pressed.connect(nodTunes.rest.bind(20.0))
	nodPause.pressed.connect(_pause)
	$Column/Player/Rewind.pressed.connect(nodTunes.skip.bind(-1))
	$Column/Player/Forward.pressed.connect(nodTunes.skip.bind(1))
	nodTunes.song_started.connect(_show_song)
	_ready_shape()
	_ready_wavs()


func _ready_shape() -> void:
	nodKey.add_item("Auto")
	for strKey: String in NtComposer.STR_KEYS:
		nodKey.add_item(strKey)
	nodKey.item_selected.connect(_set_key)
	nodAutoBpm.toggled.connect(func(_bolOn: bool) -> void: _set_bpm())
	nodBpm.value_changed.connect(func(_fltValue: float) -> void: _set_bpm())
	nodSave.pressed.connect(_save)
	nodNewName.text_submitted.connect(func(_strText: String) -> void: _save())
	if not OS.has_feature("editor"):
		nodSave.disabled = true
		nodNewName.editable = false
		nodSaved.text = "Saving works when the demo is run from Godot"


func _ready_wavs() -> void:
	for strSlot: String in STR_SLOTS:
		nodSlots.add_item(strSlot)
	for strRate: String in STR_RATES:
		nodRates.add_item(strRate)
	nodSlots.item_selected.connect(func(_intIndex: int) -> void: _show_wavs())
	nodRates.item_selected.connect(_set_rate)
	$Column/Wavs/Load.pressed.connect(nodPicker.popup_centered_ratio.bind(0.7))
	$Column/Wavs/Clear.pressed.connect(_clear_wav)
	nodPicker.file_selected.connect(_load_wav)
	_show_wavs()


## The space bar, before it can press whichever button was clicked last. In the name box it is a space.
func _input(objEvent: InputEvent) -> void:
	var objKey: InputEventKey = objEvent as InputEventKey
	if objKey == null or objKey.keycode != KEY_SPACE or nodNewName.has_focus():
		return
	if objKey.pressed and not objKey.echo:
		_pause()
	get_viewport().set_input_as_handled()


func _process(_fltDelta: float) -> void:
	nodPause.intIcon = PlayerButton.Icon.PAUSE if nodTunes.bolOn and not nodTunes.bolPaused else PlayerButton.Icon.PLAY
	if nodAutoBpm.button_pressed and nodTunes.objSong != null:
		nodBpm.set_value_no_signal(nodTunes.objSong.fltBpm)
	if nodTunes.bolOn and not nodTunes.bolTune and not nodTunes.bolPlaying:
		nodTitle.text = _ambience_title()
	elif nodTunes.bolResting and not nodTunes.bolPlaying:
		nodTitle.text = "The tune is having a break: %d seconds left" % ceili(nodTunes.fltRestLeft)
	elif nodTunes.bolStarting and not nodTunes.bolPaused:
		nodTitle.text = "Making the sound..."
	elif nodTunes.bolPlaying or nodTunes.bolStarting:
		var objSong: NtSong = nodTunes.objSong
		nodTitle.text = "%s   |   %s, song %d   |   %s, %d bpm   |   %s, %d of %d" % [objSong.strTitle, objSong.resStyle.strName, objSong.intSeed,
			objSong.strKey, int(objSong.fltBpm), objSong.arrSections[nodTunes.intEntry], nodTunes.intEntry + 1, objSong.arrOrder.size()]
		if nodTunes.bolPaused:
			nodTitle.text = "Paused   |   " + nodTitle.text
	else:
		nodTitle.text = "Pick a style and press Play"


## Pauses, goes on from there, or starts a song if there is none.
func _pause() -> void:
	if nodTunes.bolOn:
		nodTunes.bolPaused = not nodTunes.bolPaused
	else:
		_play()


func _play() -> void:
	nodTunes.play(arrChoices[nodStyles.selected], int(nodSeed.value), 0.4)
	# With 0 it has picked one.
	nodSeed.value = nodTunes.intWaitingSeed
	_show_wavs()


## The style and the number of what is playing now, which may be the next song by itself.
func _show_song(objSong: NtSong) -> void:
	if arrChoices.has(objSong.resStyle):
		nodStyles.selected = arrChoices.find(objSong.resStyle)
	nodSeed.value = objSong.intSeed
	_show_wavs()


# ---------------------------------------------------------------- key, tempo and saving

## The first is Auto.
func _set_key(intIndex: int) -> void:
	nodTunes.intKey = intIndex - 1
	nodTunes.rewrite()


func _set_bpm() -> void:
	nodBpm.editable = not nodAutoBpm.button_pressed
	nodTunes.fltBpm = 0.0 if nodAutoBpm.button_pressed else nodBpm.value
	nodTunes.rewrite()


func _save() -> void:
	var resNew: NtStyle = nodTunes.save_style(arrChoices[nodStyles.selected], nodNewName.text)
	if resNew == null:
		nodSaved.text = "Not saved: give it a name that no style has yet"
		return
	arrChoices.append(resNew)
	nodStyles.add_item(resNew.strName)
	nodNewName.clear()
	nodNewName.release_focus()
	nodSaved.text = "Saved as %s, now in the style menu" % resNew.resource_path.get_file()


# ---------------------------------------------------------------- WAVs

## The WAVs of the style in the menu.
func _wavs() -> Dictionary[NtStyle.Slot, NtWav]:
	return arrChoices[nodStyles.selected].dicWavs


func _load_wav(strPath: String) -> void:
	var resWav: NtWav = NtWav.from_file(strPath, INT_RATES[nodRates.selected])
	if resWav == null:
		nodLoaded.text = "%s cannot be read as a WAV" % strPath.get_file()
		return
	resWav.resource_name = strPath.get_file()
	_put_wav(resWav)


func _clear_wav() -> void:
	_put_wav(null)


## A new one, as what was worked out for the old rate no longer holds.
func _set_rate(intIndex: int) -> void:
	var resOld: NtWav = _wavs().get(nodSlots.selected)
	if resOld == null:
		return
	var resWav: NtWav = NtWav.new()
	resWav.resource_name = resOld.resource_name
	resWav.sndWav = resOld.sndWav
	resWav.fltDb = resOld.fltDb
	resWav.fltNote = resOld.fltNote
	resWav.intRate = INT_RATES[intIndex]
	_put_wav(resWav)


## Into the slot that is picked, or out of it with null. The song goes on with it from the next four bars.
func _put_wav(resWav: NtWav) -> void:
	if resWav == null:
		_wavs().erase(nodSlots.selected)
	else:
		_wavs()[nodSlots.selected as NtStyle.Slot] = resWav
	nodTunes.rewrite()
	_show_wavs()


func _show_wavs() -> void:
	var resHere: NtWav = _wavs().get(nodSlots.selected)
	if resHere != null:
		nodRates.selected = maxi(INT_RATES.find(resHere.intRate), 0)
	var pckAll: PackedStringArray = PackedStringArray()
	for intSlot: NtStyle.Slot in _wavs():
		pckAll.append("%s: %s" % [STR_SLOTS[intSlot].get_slice(" (", 0), _wavs()[intSlot].resource_name])
	nodLoaded.text = "%s plays no WAVs yet" % arrChoices[nodStyles.selected].strName if pckAll.is_empty() else ",  ".join(pckAll)


func _random() -> void:
	nodStyles.selected = randi() % nodStyles.item_count
	nodSeed.value = randi_range(1, 99999)
	_play()


## The first is nobody's area.
func _enter(intIndex: int) -> void:
	nodTunes.enter_area(arrAreas[intIndex - 1] if intIndex > 0 else null)


## The first is the area's own.
func _pick_ambience(intIndex: int) -> void:
	nodTunes.play_ambience(arrAmbiences[intIndex - 1] if intIndex > 0 else null)
	if not nodTunes.bolTune:
		_wake()


func _switch(bolTo: bool, strWhat: String) -> void:
	nodTunes.set(strWhat, bolTo)
	_wake()


## Starts playing, if nothing has been yet or it was stopped.
func _wake() -> void:
	if not nodTunes.bolOn and (nodTunes.bolTune or nodTunes.bolAmbience):
		_play()


func _ambience_title() -> String:
	if not nodTunes.bolAmbience:
		return "The tune and the ambience are both off"
	if nodTunes.ambience() == null:
		return "The tune is off, and there is no ambience here: pick one below"
	return "The tune is off   |   %s ambience%s" % [nodTunes.ambience().strName, "" if nodTunes.nodAmbience.is_heard() else ", being made..."]
