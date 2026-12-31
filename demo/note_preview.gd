class_name NotePreview
extends AudioStreamPlayer
## Plays one note of an instrument by itself, as it is typed. It makes its own samples, a little each frame, apart from those of the song.

const FLT_BPM: float = 100.0
## The rows a note is held, and the rows until it is cut off.
const INT_HELD: int = 5
const INT_LENGTH: int = 14
const FLT_FRAME_MS: float = 6.0
const FLT_DB: float = -6.0

var intRate: int = 32000
var dicSamples: Dictionary[Resource, Dictionary] = {}
## By instrument, the one that is played for it: a WAV gets one of its own, as the song's is worked on by another thread.
var dicOwn: Dictionary[Resource, Resource] = {}
var objJob: NtRenderJob


func _ready() -> void:
	volume_db = FLT_DB
	playback_type = AudioServer.PLAYBACK_TYPE_STREAM


func strike(objOf: NtChannel, intNote: int, fltVolume: float) -> void:
	var objSong: NtSong = NtSong.new()
	objSong.fltBpm = FLT_BPM
	objSong.resStyle = NtStyle.new()
	var objChannel: NtChannel = NtChannel.new(_own(objOf.resPatch), NtPattern.INT_ROWS, objOf.fltPan, objOf.fltGain)
	objChannel.fltDetune = objOf.fltDetune
	objChannel.put(0, intNote, fltVolume)
	objChannel.put(INT_HELD, NtChannel.INT_OFF)
	var objPattern: NtPattern = NtPattern.new()
	objPattern.arrChannels.append(objChannel)
	objJob = NtRenderJob.new(objSong, objPattern, float(intRate), dicSamples)


func _own(resPatch: Resource) -> Resource:
	if resPatch.get("resWav") == null:
		return resPatch
	if not dicOwn.has(resPatch):
		dicOwn[resPatch] = resPatch.duplicate()
		dicOwn[resPatch].set("resWav", (resPatch.get("resWav") as NtWav).duplicate())
	return dicOwn[resPatch]


func _process(_fltDelta: float) -> void:
	if objJob == null:
		return
	var intUntil: int = Time.get_ticks_usec() + int(FLT_FRAME_MS * 1000.0)
	while Time.get_ticks_usec() < intUntil:
		if objJob.step() or objJob.intTick >= INT_LENGTH * NtPattern.INT_TICKS:
			_play_it(objJob.pckOut.slice(0, objJob.intFrame))
			objJob = null
			return


func _play_it(pckSound: PackedVector2Array) -> void:
	var sndNote: AudioStreamGenerator = AudioStreamGenerator.new()
	sndNote.mix_rate_mode = AudioStreamGenerator.MIX_RATE_CUSTOM
	sndNote.mix_rate = float(intRate)
	sndNote.buffer_length = float(pckSound.size()) / float(intRate) + 0.1
	stream = sndNote
	play()
	(get_stream_playback() as AudioStreamGeneratorPlayback).push_buffer(pckSound)
