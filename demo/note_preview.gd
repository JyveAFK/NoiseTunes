class_name NotePreview
extends AudioStreamPlayer
## Plays one note of an instrument by itself, as it is typed. It makes its own samples, a little each frame, apart from those of the song.

const FLT_DB: float = -6.0

## The note is there to be heard.
signal made

var fltBpm: float = 100.0
## The rows a note is held, and the rows until it is cut off.
var intHeld: int = 5
var intLength: int = 14
## How long making it may hold up a frame, milliseconds.
var fltFrameMs: float = 6.0
## The last note that was made.
var pckLast: PackedVector2Array = PackedVector2Array()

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
	objSong.fltBpm = fltBpm
	objSong.resStyle = NtStyle.new()
	var objChannel: NtChannel = NtChannel.new(_own(objOf.resPatch), NtPattern.INT_ROWS, objOf.fltPan, objOf.fltGain)
	objChannel.fltDetune = objOf.fltDetune
	objChannel.put(0, intNote, fltVolume)
	objChannel.put(intHeld, NtChannel.INT_OFF)
	var objPattern: NtPattern = NtPattern.new()
	objPattern.arrChannels.append(objChannel)
	objJob = NtRenderJob.new(objSong, objPattern, float(intRate), dicSamples)


## An instrument has changed, so its samples are of no use any more.
func forget() -> void:
	dicSamples.clear()
	objJob = null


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
	var intUntil: int = Time.get_ticks_usec() + int(fltFrameMs * 1000.0)
	while Time.get_ticks_usec() < intUntil:
		if objJob.step() or objJob.intTick >= intLength * NtPattern.INT_TICKS:
			_play_it(objJob.pckOut.slice(0, objJob.intFrame))
			objJob = null
			return


func _play_it(pckSound: PackedVector2Array) -> void:
	pckLast = pckSound
	made.emit()
	var sndNote: AudioStreamGenerator = AudioStreamGenerator.new()
	sndNote.mix_rate_mode = AudioStreamGenerator.MIX_RATE_CUSTOM
	sndNote.mix_rate = float(intRate)
	sndNote.buffer_length = float(pckSound.size()) / float(intRate) + 0.1
	stream = sndNote
	play()
	(get_stream_playback() as AudioStreamGeneratorPlayback).push_buffer(pckSound)
