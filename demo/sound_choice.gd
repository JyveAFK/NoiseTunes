class_name SoundChoice
extends RefCounted
## What is picked for one style in the sound editor, by type (SoundList). The style itself only changes with apply().

## A loop's length for each WAV of an ambience, seconds: no two alike, so that together they take very long to repeat.
const FLT_LOOPS: Array[float] = [37.0, 43.0, 31.0, 47.0, 41.0, 53.0]

var resStyle: NtStyle
## The ambience it has without any WAVs, or null.
var resGenerated: NtAmbience
## By type, an array of SoundFiles: those picked, and those that came with the style, as in one that was saved.
var arrPicked: Array[Array] = []
var arrOwn: Array[Array] = []
## By type, the marks of what the style plays now.
var pckDone: PackedStringArray = PackedStringArray()
## The ambience that was last made for it, ready to play. It stays the one before while a new one is being made.
var objMade: NtAmbienceJob


func _init(resNewStyle: NtStyle, resNewGenerated: NtAmbience) -> void:
	resStyle = resNewStyle
	resGenerated = resNewGenerated
	for intType: int in SoundList.INT_TYPES:
		var arrHere: Array[SoundFile] = []
		if intType == SoundList.INT_AMBIENCE:
			for resLayer: NtAmbienceLayer in wav_layers(resStyle.resAmbience):
				var objHeld: SoundFile = SoundFile.from_wav(resLayer.resWav)
				objHeld.resLayer = resLayer
				objHeld.fltStretch = resLayer.fltStretch
				arrHere.append(objHeld)
		elif resStyle.dicWavs.get(intType) != null:
			arrHere.append(SoundFile.from_wav(resStyle.dicWavs[intType]))
		arrOwn.append(arrHere)
		arrPicked.append(arrHere.duplicate())
		pckDone.append(_mark(intType))


## The layers of an ambience that play a WAV.
static func wav_layers(resOf: NtAmbience) -> Array[NtAmbienceLayer]:
	var arrOut: Array[NtAmbienceLayer] = []
	if resOf != null:
		for resLayer: NtAmbienceLayer in resOf.arrLayers:
			if resLayer != null and resLayer.resWav != null:
				arrOut.append(resLayer)
	return arrOut


func is_picked(intType: int, objSound: SoundFile) -> bool:
	return arrPicked[intType].has(objSound)


## The ambience plays any number of them, everything else only one.
func pick(intType: int, objSound: SoundFile, bolOn: bool) -> void:
	arrPicked[intType].erase(objSound)
	if not bolOn:
		return
	if intType != SoundList.INT_AMBIENCE:
		arrPicked[intType].clear()
	arrPicked[intType].append(objSound)


func clear(intType: int) -> void:
	arrPicked[intType].clear()


func is_changed(intType: int) -> bool:
	return _mark(intType) != pckDone[intType]


## Puts what is picked for a type into the style. What cannot be read is no longer picked, and comes back by name.
func apply(intType: int) -> PackedStringArray:
	var pckLost: PackedStringArray = PackedStringArray()
	for objSound: SoundFile in arrPicked[intType].duplicate():
		if objSound.wav() == null:
			pckLost.append(objSound.strName)
			arrPicked[intType].erase(objSound)
	if not is_changed(intType):
		return pckLost
	pckDone[intType] = _mark(intType)
	if intType == SoundList.INT_AMBIENCE:
		resStyle.resAmbience = _make_ambience()
	elif arrPicked[intType].is_empty():
		resStyle.dicWavs.erase(intType)
	else:
		resStyle.dicWavs[intType as NtStyle.Slot] = (arrPicked[intType][0] as SoundFile).wav()
	return pckLost


func _make_ambience() -> NtAmbience:
	var arrSounds: Array = arrPicked[SoundList.INT_AMBIENCE]
	if arrSounds.is_empty():
		return resGenerated
	var resNew: NtAmbience = NtAmbience.new()
	resNew.strName = resStyle.strName
	for objSound: SoundFile in arrSounds:
		var resLayer: NtAmbienceLayer
		if objSound.resLayer != null:
			resLayer = objSound.resLayer.duplicate() as NtAmbienceLayer
		else:
			resLayer = NtAmbienceLayer.new()
			resLayer.fltSeconds = FLT_LOOPS[resNew.arrLayers.size() % FLT_LOOPS.size()]
		resLayer.resWav = objSound.wav()
		resLayer.fltStretch = objSound.fltStretch
		resNew.arrLayers.append(resLayer)
	return resNew


func _mark(intType: int) -> String:
	var pckMarks: PackedStringArray = PackedStringArray()
	for objSound: SoundFile in arrPicked[intType]:
		pckMarks.append(objSound.mark(intType == SoundList.INT_AMBIENCE))
	pckMarks.sort()
	return "\n".join(pckMarks)
