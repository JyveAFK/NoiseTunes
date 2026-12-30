extends Control
## Try the music out: pick a style and a song number, turn how much is going on up and down, change the weather, and walk
## into another faction's area. The bottom row is the ambience under the tune, and the tune's breaks.

@onready var nodTunes: NoiseTunes = $NoiseTunes
@onready var nodView: TrackerView = $Column/Tracker
@onready var nodStyles: OptionButton = $Column/Top/Style
@onready var nodSeed: SpinBox = $Column/Top/Seed
@onready var nodTitle: Label = $Column/Title
@onready var nodArea: OptionButton = $Column/Top/Area
@onready var nodAmbiences: OptionButton = $Column/Under/Ambience
@onready var nodAreaBars: SpinBox = $Column/Top/AreaBars

var arrChoices: Array[NtStyle] = []
var arrAreas: Array[NtStyle] = []
var arrAmbiences: Array[NtAmbience] = []


func _ready() -> void:
	nodView.nodTunes = nodTunes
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
	for strSlider: String in ["Intensity", "Muffled", "Rain", "Dawn", "Tension"]:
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


func _process(_fltDelta: float) -> void:
	if nodTunes.bolOn and not nodTunes.bolTune and not nodTunes.bolPlaying:
		nodTitle.text = _ambience_title()
	elif nodTunes.bolResting and not nodTunes.bolPlaying:
		nodTitle.text = "The tune is having a break: %d seconds left" % ceili(nodTunes.fltRestLeft)
	elif nodTunes.bolStarting:
		nodTitle.text = "Making the first bars..."
	elif nodTunes.bolPlaying:
		var objSong: NtSong = nodTunes.objSong
		nodTitle.text = "%s   |   %s, song %d   |   %s, %d bpm   |   %s, %d of %d" % [objSong.strTitle, objSong.resStyle.strName, objSong.intSeed,
			objSong.strKey, int(objSong.fltBpm), objSong.arrSections[nodTunes.intEntry], nodTunes.intEntry + 1, objSong.arrOrder.size()]
	else:
		nodTitle.text = "Pick a style and press Play"


func _play() -> void:
	nodTunes.play(arrChoices[nodStyles.selected], int(nodSeed.value), 0.4)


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
