class_name SoundFile
extends RefCounted
## A WAV that the sound editor can pick: one of the user's files, or one that a saved style holds in itself.

## What its sample rate can be set to; 0 is as the file says.
const INT_RATES: Array[int] = [0, 8287, 16574]
const STR_RATES: Array[String] = ["Rate: as the file says", "Rate: 8287 (Amiga)", "Rate: 16574 (Amiga, snappy drums)"]
const FLT_STRETCH: float = 20.0

## Where it is on the disk. Empty: it is held in a style.
var strPath: String = ""
var strName: String = ""
var intRate: int = 0
## How many times slower the ambience plays it.
var fltStretch: float = FLT_STRETCH
## The layer it came from, for one that a style's ambience holds: its other settings are kept.
var resLayer: NtAmbienceLayer
## Read from the disk once it is needed.
var resWav: NtWav


static func from_path(strNewPath: String) -> SoundFile:
	var objNew: SoundFile = SoundFile.new()
	objNew.strPath = strNewPath
	objNew.strName = strNewPath.get_file()
	return objNew


static func from_wav(resHeld: NtWav) -> SoundFile:
	var objNew: SoundFile = SoundFile.new()
	objNew.resWav = resHeld
	objNew.intRate = resHeld.intRate
	objNew.strName = resHeld.resource_name if not resHeld.resource_name.is_empty() else "WAV"
	return objNew


## Whether it can be used: a file may have been moved since it was put on the list.
func is_there() -> bool:
	return resWav != null or FileAccess.file_exists(strPath)


## Null if it cannot be read. A new one after a change of rate, as what was worked out for the old rate no longer holds.
func wav() -> NtWav:
	if resWav == null:
		if not FileAccess.file_exists(strPath):
			return null
		resWav = NtWav.from_file(strPath, intRate)
		if resWav != null:
			resWav.resource_name = strName
	elif resWav.intRate != intRate:
		var resOld: NtWav = resWav
		resWav = NtWav.new()
		resWav.resource_name = strName
		resWav.sndWav = resOld.sndWav
		resWav.fltDb = resOld.fltDb
		resWav.fltNote = resOld.fltNote
		resWav.intRate = intRate
	return resWav


## Tells whether anything about it has changed since it was last put to use.
func mark(bolAmbience: bool) -> String:
	var strFile: String = strPath if not strPath.is_empty() else "%s %d" % [strName, get_instance_id()]
	return "%s|%d|%s" % [strFile, intRate, fltStretch if bolAmbience else 0.0]


## The WAV by itself, at its rate, without the offset that would make it click. Null if it cannot be read.
func preview() -> AudioStreamWAV:
	if wav() == null:
		return null
	# A copy, as the tune may be working out the same WAV on its thread. As a drum, its pitch is not looked for, which is quick.
	var objVoice: NtWavVoice = NtWavVoice.new(resWav.duplicate() as NtWav, true, false, 32000.0)
	while not objVoice.step():
		pass
	var objSample: NtSample = objVoice.objSample
	var pckBytes: PackedByteArray = PackedByteArray()
	pckBytes.resize(objSample.pckData.size() * 2)
	for intFrame: int in objSample.pckData.size():
		pckBytes.encode_s16(intFrame * 2, int(clampf(objSample.pckData[intFrame] * objSample.fltLevel, -1.0, 1.0) * 32767.0))
	var sndOut: AudioStreamWAV = AudioStreamWAV.new()
	sndOut.format = AudioStreamWAV.FORMAT_16_BITS
	sndOut.mix_rate = roundi(objVoice.fltRate)
	sndOut.data = pckBytes
	return sndOut
