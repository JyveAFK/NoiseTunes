extends Control
## Try the music out: pick a style and a song number, pause with the space bar, turn how much is going on up and down, change its mood, and walk
## into another faction's area. Click a block of the song to jump there. The row under the tracker sets the key and the tempo, saves them as a
## new style, and saves songs to play again. The bottom row is the ambience under the tune, and the tune's breaks. The button at the top right
## swaps all of it for the SoundEditor, where WAVs take the place of a style's sounds, and the one beside it for the SongEditor, where
## the notes can be changed. "Synth" swaps it for the SynthEditor, to make instruments.

@onready var nodTunes: NoiseTunes = $NoiseTunes
@onready var nodView: TrackerView = $Column/Tracker
@onready var nodStyles: OptionButton = $Column/Top/Style
@onready var nodSeed: SpinBox = $Column/Top/Seed
@onready var nodTitle: Label = $Column/Player/Title
@onready var nodPause: PlayerButton = $Column/Player/Pause
@onready var nodStop: PlayerButton = $Column/Player/Stop
@onready var nodArea: OptionButton = $Column/Top/Area
@onready var nodAmbiences: OptionButton = $Column/Under/Ambience
@onready var nodAreaBars: SpinBox = $Column/Top/AreaBars
@onready var nodStrip: SongStrip = $Column/Strip
@onready var nodKey: OptionButton = $Column/Shape/Key
@onready var nodAutoBpm: CheckBox = $Column/Shape/AutoBpm
@onready var nodBpm: SpinBox = $Column/Shape/Bpm
@onready var nodNewName: LineEdit = $Column/Shape/NewName
@onready var nodSave: Button = $Column/Shape/Save
@onready var nodSaveSong: Button = $Column/Shape/SaveSong
@onready var nodSongs: OptionButton = $Column/Shape/Songs
@onready var nodSaved: Label = $Column/Shape/Saved
@onready var nodEditor: SoundEditor = $Column/Editor
@onready var nodSounds: Button = $Column/Player/Sounds
@onready var nodSongEditor: SongEditor = $Column/SongEditor
@onready var nodNotes: Button = $Column/Player/Notes
@onready var nodSynth: Button = $Column/Player/Synth

var nodSynthEditor: SynthEditor = SynthEditor.new()
var arrChoices: Array[NtStyle] = []
var arrAreas: Array[NtStyle] = []
var arrAmbiences: Array[NtAmbience] = []
var arrSongs: Array[NtSong] = []


func _ready() -> void:
	nodView.nodTunes = nodTunes
	nodStrip.nodTunes = nodTunes
	arrAreas = NoiseTunes.faction_styles()
	arrChoices = nodTunes.arrStyles + arrAreas + NoiseTunes.clan_styles() + NoiseTunes.train_styles()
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
	_ready_editor()


func _ready_shape() -> void:
	nodKey.add_item("Auto")
	for strKey: String in NtComposer.STR_KEYS:
		nodKey.add_item(strKey)
	nodKey.item_selected.connect(_set_key)
	nodAutoBpm.toggled.connect(func(_bolOn: bool) -> void: _set_bpm())
	nodBpm.value_changed.connect(func(_fltValue: float) -> void: _set_bpm())
	nodSave.pressed.connect(_save)
	nodSaveSong.pressed.connect(_save_song)
	nodSongs.item_selected.connect(_play_saved)
	arrSongs = NoiseTunes.all_songs()
	_list_songs(0)
	if not OS.has_feature("editor"):
		nodSave.disabled = true
		nodSaveSong.disabled = true
		nodNewName.editable = false
		nodSaved.text = "Saving works when the demo is run from Godot"


func _ready_editor() -> void:
	nodEditor.nodTunes = nodTunes
	nodEditor.arrStyles = arrChoices
	nodEditor.tune_wanted.connect(_hear_tune)
	nodEditor.nodInclude.toggled.connect($Column/Under/AmbienceOn.set_pressed_no_signal)
	nodStop.pressed.connect(_stop)
	nodEditor.listening.connect(_hear_ambience)
	nodSounds.pressed.connect(func() -> void: _show_editor(not nodEditor.visible))
	nodSongEditor.nodTunes = nodTunes
	nodSongEditor.saved.connect(_add_song)
	nodNotes.pressed.connect(func() -> void: _show_song_editor(not nodSongEditor.visible))
	nodSynthEditor.nodTunes = nodTunes
	nodSynthEditor.hide()
	$Column.add_child(nodSynthEditor)
	nodSynthEditor.tune_wanted.connect(_hear_tune)
	nodSynth.pressed.connect(func() -> void: _show_synth(not nodSynthEditor.visible))


## The space bar, before it can press whichever button was clicked last. In a name it is a space.
func _input(objEvent: InputEvent) -> void:
	var objKey: InputEventKey = objEvent as InputEventKey
	if objKey == null or objKey.keycode != KEY_SPACE or nodNewName.has_focus() or nodSongEditor.is_typing() or nodSynthEditor.is_typing():
		return
	if objKey.pressed and not objKey.echo:
		_pause()
	get_viewport().set_input_as_handled()


func _process(_fltDelta: float) -> void:
	var bolGoing: bool = nodEditor.is_tune_playing() if nodEditor.visible else nodTunes.bolOn and not nodTunes.bolPaused
	nodPause.intIcon = PlayerButton.Icon.PAUSE if bolGoing else PlayerButton.Icon.PLAY
	nodStop.disabled = not nodTunes.bolOn or nodEditor.is_listening()
	$Column/Player/Rewind.disabled = nodEditor.is_listening()
	$Column/Player/Forward.disabled = nodEditor.is_listening()
	# A saved song has its own key and tempo.
	var bolSaved: bool = nodTunes.bolOn and nodTunes.objSong != null and nodTunes.objSong.bolWritten
	nodKey.disabled = bolSaved
	nodAutoBpm.disabled = bolSaved
	nodBpm.editable = not bolSaved and not nodAutoBpm.button_pressed
	if nodAutoBpm.button_pressed and nodTunes.objSong != null:
		nodBpm.set_value_no_signal(nodTunes.objSong.fltBpm)
	if nodEditor.is_listening():
		nodTitle.text = "Only the ambience of %s" % nodEditor.objListening.resStyle.strName
	elif nodTunes.bolOn and not nodTunes.bolTune and not nodTunes.bolPlaying:
		nodTitle.text = _ambience_title()
	elif nodTunes.bolResting and not nodTunes.bolPlaying:
		nodTitle.text = "The tune is having a break: %d seconds left" % ceili(nodTunes.fltRestLeft)
	elif nodTunes.bolStarting and not nodTunes.bolPaused:
		nodTitle.text = "Making the sound..."
	elif nodTunes.bolPlaying or nodTunes.bolStarting:
		var objNow: NoiseTunes.Place = nodTunes.place()
		var objSong: NtSong = objNow.objSong
		var strFrom: String = "saved song" if objSong.bolWritten else "song %d" % objSong.intSeed
		nodTitle.text = "%s   |   %s, %s   |   %s, %d bpm   |   %s, %d of %d" % ["Untitled" if objSong.strTitle.is_empty() else objSong.strTitle, objSong.resStyle.strName, strFrom,
			objSong.strKey, int(objSong.fltBpm), objSong.arrSections[objNow.intEntry], objNow.intEntry + 1, objSong.arrOrder.size()]
		if nodTunes.bolPaused:
			nodTitle.text = "Paused   |   " + nodTitle.text
	else:
		nodTitle.text = "Pick a style and press Play"


## Pauses, goes on from there, or starts a song if there is none.
func _pause() -> void:
	if nodEditor.visible and not nodEditor.is_tune_playing():
		nodEditor.play_tune()
	elif nodTunes.bolOn:
		nodTunes.bolPaused = not nodTunes.bolPaused
	elif nodSongEditor.visible:
		nodSongEditor.play()
	else:
		_play()


func _play() -> void:
	nodTunes.play(arrChoices[nodStyles.selected], int(nodSeed.value), 0.4)
	# With 0 it has picked one.
	nodSeed.value = nodTunes.intWaitingSeed


## The style and the number of what is playing now, which may be the next song by itself.
func _show_song(objSong: NtSong) -> void:
	nodSongs.selected = nodSongs.selected if objSong.bolWritten else 0
	if arrChoices.has(objSong.resStyle):
		nodStyles.selected = arrChoices.find(objSong.resStyle)
	nodSeed.value = objSong.intSeed


# ---------------------------------------------------------------- key, tempo and saving

## The first is Auto.
func _set_key(intIndex: int) -> void:
	nodTunes.intKey = intIndex - 1
	nodTunes.rewrite()


func _set_bpm() -> void:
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


## The first is no saved song.
func _list_songs(intPicked: int) -> void:
	nodSongs.clear()
	nodSongs.add_item("Saved songs" if not arrSongs.is_empty() else "No saved songs yet")
	for objSaved: NtSong in arrSongs:
		nodSongs.add_item(objSaved.strTitle)
	nodSongs.selected = intPicked
	nodSongs.disabled = arrSongs.is_empty()


func _add_song(objNew: NtSong) -> void:
	if not arrSongs.has(objNew):
		arrSongs.append(objNew)
	_list_songs(nodSongs.selected)


func _play_saved(intIndex: int) -> void:
	if intIndex > 0:
		nodTunes.play_song(arrSongs[intIndex - 1], true, 0.4)
	elif nodTunes.objSong != null and nodTunes.objSong.bolWritten:
		_play()


func _save_song() -> void:
	if nodTunes.objSong == null:
		nodSaved.text = "Play the song first"
		return
	var objNew: NtSong = nodTunes.save_song(nodTunes.objSong, nodNewName.text)
	if objNew == null:
		nodSaved.text = "Not saved: give it a name that no song has yet"
		return
	_add_song(objNew)
	nodNewName.clear()
	nodNewName.release_focus()
	nodSaved.text = "Saved as songs/%s" % objNew.resource_path.get_file()


# ---------------------------------------------------------------- the sound editor

## Swaps everything but the player's own row for one of the editors, or back.
func _swap_rows(bolOn: bool) -> void:
	for nodRow: Control in $Column.get_children():
		if nodRow != nodEditor and nodRow != nodSongEditor and nodRow != nodSynthEditor and nodRow != $Column/Player:
			nodRow.visible = not bolOn


func _show_editor(bolOn: bool) -> void:
	_swap_rows(bolOn)
	nodSounds.text = "Back to the player" if bolOn else "Sounds and ambience"
	nodNotes.visible = not bolOn
	nodSynth.visible = not bolOn
	nodStop.visible = bolOn
	if bolOn:
		nodEditor.open(arrChoices[nodStyles.selected])
	else:
		nodEditor.close()


func _show_song_editor(bolOn: bool) -> void:
	_swap_rows(bolOn)
	nodNotes.text = "Back to the player" if bolOn else "Edit song"
	nodSounds.visible = not bolOn
	nodSynth.visible = not bolOn
	if bolOn:
		nodSongEditor.open(func() -> NtSong: return NtComposer.compose(arrChoices[nodStyles.selected], maxi(int(nodSeed.value), 1)))
	else:
		nodSongEditor.close()


func _show_synth(bolOn: bool) -> void:
	_swap_rows(bolOn)
	nodSynth.text = "Back to the player" if bolOn else "Synth"
	nodNotes.visible = not bolOn
	nodSounds.visible = not bolOn
	nodStop.visible = bolOn
	if bolOn:
		nodSynthEditor.open()
	else:
		nodSynthEditor.close()


## The editor plays the tune of a style. New sounds are heard at once, from the start of the four bars it was in.
func _hear_tune(resStyle: NtStyle, bolNew: bool) -> void:
	nodTunes.bolTune = true
	$Column/Under/TuneOn.set_pressed_no_signal(true)
	if resStyle.resAmbience != null:
		_free_ambience()
	_leave_area(resStyle)
	if not _is_on(resStyle):
		nodStyles.selected = arrChoices.find(resStyle)
		_play()
		return
	if bolNew:
		# Asked for before the rewrite too: without a place to go to, a song in its last four bars would keep its old sounds.
		nodTunes.jump_to(nodTunes.intEntry)
		nodTunes.rewrite()
		nodTunes.jump_to(nodTunes.intEntry, true)
	nodTunes.bolPaused = false


## Fades out the tune, and the ambience under it as fast.
func _stop() -> void:
	nodTunes.stop()
	nodTunes.bolSwitched = true


## The editor plays a style's ambience by itself. A song of the style is on with it, for its key, but not heard.
func _hear_ambience(resStyle: NtStyle) -> void:
	_free_ambience()
	_leave_area(resStyle)
	if not _is_on(resStyle):
		nodStyles.selected = arrChoices.find(resStyle)
		_play()
	elif nodTunes.bolPaused:
		# From the start of these four bars later on, so that the tune is not heard for a moment now.
		nodTunes.skip(0)
	nodTunes.bolPaused = false


## Back to the ambience that goes with the style or the area.
func _free_ambience() -> void:
	nodAmbiences.selected = 0
	nodTunes.play_ambience(null)


## Out of another style's area, as its ambience and next song would take this one's place.
func _leave_area(resStyle: NtStyle) -> void:
	if nodTunes.resArea != null and nodTunes.resArea != resStyle:
		var intArea: int = arrAreas.find(resStyle) + 1
		nodArea.selected = intArea
		_enter(intArea)


## Whether a made-up song of this style is on.
func _is_on(resStyle: NtStyle) -> bool:
	return nodTunes.bolOn and not nodTunes.bolWaiting and not nodTunes.bolResting and nodTunes.objSong.resStyle == resStyle and not nodTunes.objSong.bolWritten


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
