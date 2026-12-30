extends Control
## Try the music out: pick a style and a song number, and turn how much is going on up and down.

@onready var nodTunes: NoiseTunes = $NoiseTunes
@onready var nodView: TrackerView = $Column/Tracker
@onready var nodStyles: OptionButton = $Column/Top/Style
@onready var nodSeed: SpinBox = $Column/Top/Seed
@onready var nodTitle: Label = $Column/Title
@onready var nodIntensity: HSlider = $Column/Bottom/Intensity
@onready var nodMuffled: HSlider = $Column/Bottom/Muffled


func _ready() -> void:
	nodView.nodTunes = nodTunes
	for resStyle: NtStyle in nodTunes.arrStyles:
		nodStyles.add_item(resStyle.strName)
	nodStyles.item_selected.connect(func(_intIndex: int) -> void: _play())
	$Column/Top/Play.pressed.connect(_play)
	$Column/Top/Random.pressed.connect(_random)
	$Column/Top/Stop.pressed.connect(nodTunes.stop)
	nodIntensity.value_changed.connect(func(fltValue: float) -> void: nodTunes.fltIntensity = fltValue)
	nodMuffled.value_changed.connect(func(fltValue: float) -> void: nodTunes.fltMuffled = fltValue)


func _process(_fltDelta: float) -> void:
	if nodTunes.bolStarting:
		nodTitle.text = "Making the first bars..."
	elif nodTunes.bolPlaying:
		var objSong: NtSong = nodTunes.objSong
		nodTitle.text = "%s   |   %s, song %d   |   %s, %d bpm   |   %s, %d of %d" % [objSong.strTitle, objSong.resStyle.strName, objSong.intSeed,
			objSong.strKey, int(objSong.fltBpm), objSong.arrSections[nodTunes.intEntry], nodTunes.intEntry + 1, objSong.arrOrder.size()]
	else:
		nodTitle.text = "Pick a style and press Play"


func _play() -> void:
	nodTunes.play(nodTunes.arrStyles[nodStyles.selected], int(nodSeed.value), 0.4)


func _random() -> void:
	nodStyles.selected = randi() % nodStyles.item_count
	nodSeed.value = randi_range(1, 99999)
	_play()
