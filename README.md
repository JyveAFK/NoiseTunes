# NoiseTunes

Endless procedural synthwave for Godot 4.8, made the way an Amiga tracker makes it: short synth samples, 64-row
patterns, channels, and tick effects such as the 0xy arpeggio. Made for [BubbleCity](https://github.com/JyveAFK/BubbleCity),
but it stands alone. Everything is GDScript: no sound files needed, no native plugin.

Open the project and press Play for a demo with a tracker display. Pick a style and a song number; the same two
always give the same song. Song number 0 picks one for you and shows its number.

In the demo you can also:

- **Pause:** the space bar or the button in the middle, and again to go on from the same spot. The buttons beside it go to the previous
  or the next four bars at once, with a short silence if those still have to be made.
- **Jump around:** the blocks above the tracker are the song, four bars each. Click one, and the song goes there when the bars that are
  playing end.
- **Set the key and the BPM:** both are Auto until you change them. The song that is playing follows from the next four bars on.
- **Save as style:** writes the style, with your key, BPM and WAVs, to a new file beside the one it came from, and adds it to the menu.
  What is on Auto stays as it was in the style. Song numbers keep their tunes. It only works when the demo is run from Godot.
- **Save a song:** give it a name, and "Save song" keeps the song that is playing, note for note, in a file of its own. The menu beside it plays
  it again, round and round, until you play something else. It has its own key and BPM. This too only saves when the demo is run from Godot.
- **Edit a song:** "Edit song" opens the song that is playing in a note editor, on a screen of its own. See below.
- **Use your own WAVs:** the button "Sounds and ambience" opens a screen of its own. Pick a style and a type of sound, add WAVs to that
  type's list by loading or dropping them, pick the one to play, and press play at the top: nothing changes before that. "Clear selection" goes back to
  the generated sound. The ambience can play several at once, each with its own stretch. Set the rate where a file has it wrong; a new
  one starts with the rate of the last. The lists are remembered as file paths in Godot's user data folder. What is picked belongs to the style
  until you close the demo, or for good with Save as style. A saved style holds the sounds themselves, so check you may share them
  before you commit the file.
- **Make the ambience and hear it alone:** that screen's Ambience page has its own Generate, Play and Stop, and shows whether there is Nothing,
  or it is Generating, Generated or Changed since. Play is louder than under a tune, and has the last one that was made until you generate again. The play
  button at the top plays the tune, with or without the ambience by "Include ambience". Starting either stops the other.

- **Make a sound of your own:** "Synth" opens a synth on a screen of its own. See below.

Songs do not all start alike: some build up over eight bars, some kick straight in, and the Undead creep up on you. Some
have a middle 8, some do not.

### The note editor

It opens the song that is playing, made-up or saved, to be changed, or press "New empty song" to write one with the same instruments, key and tempo.
For other instruments, first play a song of another style or number, or pick your WAVs for it.

- **Notes:** type them as on a piano, Z to M for the lower octave and Q to U for the upper. 1 ends a note, Delete clears. You hear each as you type it, and the
  song has it a moment later. Hold shift to only hear a note: nothing is written, and the cursor stays. With "Step after each note" off, each key writes its
  note and the cursor stays too. Drag, or hold shift with the arrows, to select; click a channel's name for all of it.
- **Copying notes:** Ctrl+C, Ctrl+X and Ctrl+V, in the same block or any other. The pitch buttons move what is selected up or down; in a selection with
  other parts, the drums stay as they are.
- **Blocks:** the row at the top is the song, four bars each. "Repeat" puts the same block in once more, so that a change to one is made in both. "Copy
  as new" makes a copy to change by itself, and "Make its own" does that to a block that is there already. Drag blocks to move them.
- **What plays the same:** made-up songs use the same bass, drums and so on in several blocks. A bar under a block, and the line at the bottom, tell where
  else a change is made.
- **Loop this block:** on, the chosen block goes round; off, the whole song plays.
- **By themselves:** echoes follow the notes they are of, and the other parts duck under the kick where it now is. The effects of a made-up song are shown
  and copied, but cannot be typed.
- **Undo** goes back a hundred steps, also past opening another song. "Save song" saves over the song's own file if you keep its name.

### The synth

Start from any instrument, or from a plain sawtooth. Play it on the keys, Z to M and Q to U as in the note editor; with "Hear each change" on, the last note is played
again when you move a slider.

- **Waveforms:** how much there is of each: sawtooth, pulse, triangle, sine, a square an octave down, and noise. "Copies" and "Spread" make it thick.
- **Wobble:** a filter that closes and opens in time with the beat. "Swings a beat" is how often: 1 is a quarter note, 2 an eighth, 3 triplets.
- **Mouth:** says vowels. Write one or more of a, e, i, o and u, and have it go through them in each swing of the wobble or one further with each note. "Throat" makes it a giant or an
  elf, "Bite" makes it growl.
- **In the song:** "Put it in" has the song that is playing use it as its bass, lead and so on from the next four bars on, and "Save as style" in the player keeps that. "Take it out" undoes it.
- **Save instrument** writes it to `styles/instruments/`, for any style. It only works when the demo is run from Godot. Drums have no screen: open their file in the inspector.

## The styles

| Style | What it is | Tempo |
| --- | --- | --- |
| Outrun | Driving synthwave: gated snare, octave bass, big saw leads | 98 to 116 |
| Darkwave | Post-punk bass line up front, cold pads, hollow leads | 104 to 126 |
| Darksynth | Distorted galloping bass, hard kick, menacing scales | 112 to 132 |
| Neon Rain | Slow and dreamy, four-note chords, electric piano and glass | 74 to 90 |
| Cracktro | Amiga demo scene: 8-bit samples, chip arpeggio chords | 122 to 146 |
| Black Ice | Sparse and deep, nearly no drums | 60 to 74 |
| Street Magic | Ritual drums, shrine bells and exotic scales: cyberpunk with a hint of fantasy | 88 to 104 |
| Cyberpunk | Growling bass, clanking broken beat, glitchy chip arps, a siren for a lead | 100 to 115 |
| Corpo Lobby | Lovely lift music with something wrong: jazzy sevenths, a jingle that comes back out of tune, a low hum | 80 to 92 |

### Factions

In `styles/factions/`, and only played when asked for. Each has a motif, its own short tune that every one of its songs
comes back to in the chorus.

| Faction | What it is | Tempo |
| --- | --- | --- |
| Undead | Choir, tolling bells and a slow bass in a cold minor scale; its motif begins like the old funeral chant Dies Irae | 72 to 82 |
| Greenskins | Distorted bass, tribal toms and a rough war horn riff | 98 to 110 |
| Elves | Glass arps and a flute in a bright, floating scale | 84 to 96 |

### Clans

In `styles/clans/`, for the Drow clans of [Tactical Drow](https://github.com/JyveAFK/TacticalDrow), and only played when asked for. Both come back to the same motif.

| Clan | What it is | Tempo |
| --- | --- | --- |
| Ilvaren | Trip-hop that breaks into hybrid trap: upright bass and electric piano, then sliding 808s and hi-hat rolls | 70 to 78 |
| Xyrathil | An elven choir, a build-up, and a drop with talking and wobbling basses and vocal chops, in half time | 138 to 146 |

Their big part is a section named "Drop": `nodTunes.jump_to(nodTunes.objSong.section("Drop"))`.

### Train

In `styles/train/`, for a journey through the snow ([SnowTrain](https://github.com/JyveAFK/SnowTrain)), and only played when asked for.

| Style | What it is | Tempo |
| --- | --- | --- |
| Snow Ride | Music box, celeste or felt piano over a soft pad, a shaker and a few sleigh bells | 66 to 78 |
| Station | Cheerful: plucked strings and bass, brushes, a whistle or a clarinet. It starts with the tune, as a stop can be short | 98 to 114 |

## Using it in a game

Copy `addons/noise_tunes/` into the game. There is no plugin to switch on.

```gdscript
var nodTunes: NoiseTunes = NoiseTunes.new()
add_child(nodTunes)
nodTunes.play()                                                                     # any style, any song
nodTunes.play(load("res://addons/noise_tunes/styles/darkwave.tres"), 11440)         # this one, every time
nodTunes.fltIntensity = 0.5                                                         # pad, arp, bass and light drums
nodTunes.fltMuffled = 0.8                                                           # behind a menu, or indoors
nodTunes.stop()
```

When a song ends the next one starts, in any of `arrStyles`. `song_started` tells you which, for a "now playing"
card. Sound goes to a "Tunes" bus inside the game's "Music" bus if it has one.

A tune for each place, always the same one, needs no list of song numbers. Its name gives the number:

```gdscript
nodTunes.play(load("res://addons/noise_tunes/styles/train/station.tres"), NoiseTunes.number_of("Snowbrook Halt"))
```

`fltIntensity` brings the parts in one by one: pad, arp, bass, drums, lead. They always play in step, so it can
follow the game from moment to moment.

### Areas and moods

```gdscript
nodTunes.enter_area(load("res://addons/noise_tunes/styles/factions/undead.tres"))   # the player crossed over
nodTunes.intAreaBars = 0                                                            # the default: let the song finish
nodTunes.fltGloom = 0.7                                                             # rain, a cave, bad news
nodTunes.fltCalm = 0.2                                                              # sunrise, a safe house
nodTunes.fltTension = 1.0                                                           # spotted: only the bass and hum are left
```

- **Areas:** the song that is playing finishes, and the next is for the area the player is in by then. Set `intAreaBars` to 4 or
  more to change after at most that many bars, always at the end of a four-bar pattern. `enter_area(null)` is an area with no
  music of its own.
- **Gloom:** fewer and quieter drums, more pad and reverb, a softer, darker and slightly slower sound.
- **Calm:** the drums and bass thin out, and the same tunes get brighter chords.

The mix follows gloom and calm as they change, over some seconds. Tempo, chords and other drums change with the next song. The
motif, scale and instruments never change with them. Set all of these as often as you like, every frame included.

### Following the action

`NtScore` does all of the above for a game: it changes songs only when it has to, brings parts in at once and lets them go slowly, and has a drop hit on the next beat.

```gdscript
var nodScore: NtScore = NtScore.new()                                               # has a NoiseTunes of its own: nodScore.nodTunes
add_child(nodScore)
nodScore.go_to(resCastle)                                                           # an NtTrack: a style, a song number, how loud
nodScore.fltIntensity = 0.4                                                         # exploring; as often as you like
nodScore.fltTension = 1.0                                                           # somebody heard you
nodScore.bolAction = true                                                           # a fight: to the drop, and false: back to the verse
nodScore.go_to(resAlarm, 0.3)                                                       # cuts to another song
```

- **The drop:** in an `NtTrack`, `strAction = "Drop"` and `strCalm = "Verse,Break,Verse2"` name sections of the style's form. The calm ones go round until there is action, and the drop until it is over.
- `nodTunes.prepare(intEntry)` is what makes that quick: it has an entry of the song made early, so that `jump_to(intEntry, true)` leaves no silence.

### Key, tempo and place in the song

```gdscript
nodTunes.intKey = 9                                                                 # every song in A (0 is C); -1: the style's choice
nodTunes.fltBpm = 100.0                                                             # exactly, in any mood; 0: the style's choice
nodTunes.rewrite()                                                                  # the song that is playing follows too, or its style's new WAVs
nodTunes.jump_to(6)                                                                 # an entry of objSong.arrOrder, at the end of these four bars
nodTunes.jump_to(6, true)                                                           # at once, silent until it is made; skip(1), skip(-1): next, previous
nodTunes.bolPaused = true                                                           # holds it all, the ambience too; false: on from the same spot
nodTunes.save_style(load("res://addons/noise_tunes/styles/darkwave.tres"), "Dark A") # a new file; only when run from Godot
nodTunes.place()                                                                    # what is heard now: its objSong, intEntry and intRow (0 to 63). row() and nodTunes.intEntry run about a second ahead
```

- `intKey` and `fltBpm` count from the next song on. They move a song without changing its tune.
- `rewrite()` and `jump_to()` wait for the end of the four bars, and for the sound to be made, so the music stays in time.
- A style has its own `Key`, and `Tunes Of`: the name of a style whose tunes its song numbers give.

### Saved songs

A tune for one person or place, the same every time:

```gdscript
nodTunes.play_song(load("res://addons/noise_tunes/songs/barkeeper.tres"))           # round and round, until play() or stop()
nodTunes.play()                                                                     # back to made-up songs, the area's if it has any
nodTunes.play_song(load("res://addons/noise_tunes/songs/barkeeper.tres"), false)    # once, then made-up songs
nodTunes.save_song(nodTunes.objSong, "Barkeeper")                                   # a new file in songs/; only when run from Godot
nodTunes.update_song(objChanged)                                                    # the saved song that is playing goes on as this version of it
nodTunes.bolLoopEntry = true                                                        # the four bars that are playing go round and round
```

- **What is in the file:** the notes, order, key, tempo and instruments, some 50 to 120 KB. It does not need its song number any more, so it stays
  the same whatever becomes of the composer. An instrument is a link to its own file, and swing, reverb and ambience are those of its style.
- **WAVs:** a song saved with WAVs holds the sounds themselves, so check you may share them before you commit the file.
- **Areas, moods and breaks:** a song that goes round stays when the player crosses into another area, and comes back after a break. The mix
  still follows gloom, calm, tension and intensity. `intKey`, `fltBpm` and `rewrite()` leave it alone.

### Ambience and breaks

A style can have an ambience (`resAmbience`): a synth sound or a WAV stretched many times over into a slow, seamless bed, kept well
under the tune and tuned to its key. The three factions have one, and `ambiences/` also has City Night and Sewers.

```gdscript
nodTunes.bolTune = false                                                            # only the ambience; true: on from where it was
nodTunes.bolAmbience = false                                                        # only the tune
nodTunes.fltAmbienceDb = -16.0                                                      # this much quieter than the tune
nodTunes.prepare_ambience(resNextDoor)                                              # have a style's made early
nodTunes.play_ambience(load("res://addons/noise_tunes/ambiences/sewers.tres"))      # this one, whatever the area; null: the area's
nodTunes.resAmbience = load("res://addons/noise_tunes/ambiences/city.tres")         # where nothing else has one
nodTunes.bolAtScreen = true                                                         # the player is at a menu, a map or a shop
nodTunes.rest(30.0)                                                                 # a break of 30 seconds now; rest() lasts until play()
```

- **Made while the game runs**, on a thread of its own. Until it is ready, or where there is none, the tune plays alone. The last
  `intAmbienceKeep` are kept.
- **Breaks:** while the player is at a screen, the tune fades out every `vc2BreakAfter` seconds for `vc2BreakLength` seconds. The
  ambience is left alone, a little louder (`fltAmbienceLiftDb`), then a new tune fades in. Leaving the screen ends the break. Where no
  ambience is playing there is no break, unless `bolSilentBreaks` is on.
- **A paused game** counts as being at a screen, and the music plays on through it. Turn `bolPlayPaused` off for neither.
- **On and off:** `bolTune` and `bolAmbience` switch each by itself, over `fltSwitchFade` seconds. With the tune off, `play()` still
  picks the style whose ambience is heard.
- `bolBreaks` turns the breaks off. Without `bolBreaks`, the game can run it all with `rest()` and `play()`.

**One of your own:** copy a file in `ambiences/`. Each layer is an instrument (`resPatch`) or a WAV (`resWav`), the notes it holds, how far
it is stretched, how high it reaches and its loop's length. Then put it in a style's `Ambience`, or hand it to `play_ambience`.
`NtAmbiencePlayer` also works without `NoiseTunes`: add one, and set `resWanted` and `fltDb`.

## Changing the sound

- **A style:** open a file in `addons/noise_tunes/styles/`. Rhythms are written one character a step, as in a tracker
  (`X...X...X...X...`). A copy of a file in that folder is a new style.
- **A faction's motif:** `strMotif` in its style, eight bars of scale steps.
- **How its songs start:** `strIntros` in its style, one of which is picked for each song. Each is written as in `strForm`, without the
  name: `C dbpl, C dbpl` crashes straight in with the riff, and empty text goes straight to the verse.
- **A middle 8 or not:** `fltBridge`, the chance that a song has one. Without it, a verse keeps two choruses apart where it has to.
- **An instrument:** `styles/instruments/`: oscillators, filter, envelopes, wobble, mouth, bits. Styles share them. The demo's synth is the easy way.
- **Hi-hat rolls:** in the drums, `d` strikes twice in a step, `t` three times and `q` six times.
- **An 808 that slides:** in the bass, `/` slides up an octave and `_` down to the root.
- **A drop:** `arrDropBass` is the bass of the chorus, and an `r` among a line's parts in `strForm` ("Build B rpa") is a build-up: a snare that gets faster, `resRiser`, and a beat of silence.
- **Wobbles:** `strChorusWobbles` gives each step of the bass its swings a beat (`2...4...3.......`).

### Your own WAVs as instruments

A style's `dicWavs` puts a WAV in the place of any of its instruments: bass, pad, arp, lead, bell (the tune in the bridge), kick,
snare, hat, open hat, clap, tom or crash. Fill one, a few or all of them; the rest are still made up. One WAV for the lead
is enough to give a faction a voice of its own. The songs stay the same, note for note.

In the editor, open a style, add to `Wavs` under Instruments, pick the slot and give it a new `NtWav` with your WAV. In code:

```gdscript
var resElves: NtStyle = load("res://addons/noise_tunes/styles/factions/elves.tres")
var resFlute: NtWav = NtWav.new()
resFlute.sndWav = load("res://music/flute.wav")
resElves.dicWavs[NtStyle.Slot.LEAD] = resFlute
resElves.dicWavs[NtStyle.Slot.KICK] = NtWav.from_file("user://kick.wav", 8287)      # not imported, an old Amiga sample
```

- **What works best:** one clean note, not a chord or a phrase, from around the octave it will play in. It is played faster or slower
  for other notes, so far from its own it sounds thin or dull. Only the first 12 seconds are used.
- **Tuning:** the note is found by itself. If it is wrong, or there is a warning that there is no clear note, set `fltNote` (60 is
  middle C).
- **Held notes:** a loop is found too, unless the WAV has its own. Short plucked sounds are best in slots whose instrument
  does not hold its notes.
- **Loudness:** evened out to match the made-up sounds; `fltDb` turns one up or down.
- **Old samples:** Amiga samples saved as WAV often claim 44100 Hz. Set `intRate` to what they really are, often 8287 for notes and
  8287 or 16574 for drums.

There are no WAVs in this repo. Check that you may use a sample before you ship it with a game.

## How it works

| File | What |
| --- | --- |
| `noise_tunes.gd` | `NoiseTunes`: the node. Has patterns made ahead of time, plays them, mixes the parts |
| `nt_composer.gd` | `NtComposer`: a style and a seed in, an `NtSong` out: chords, bass, arps, drums and fills, and a tune with repeated motifs |
| `nt_song.gd`, `nt_pattern.gd`, `nt_channel.gd` | The song: the order list, four-bar patterns, and rows of note, volume and effect. All of it can be saved in a file |
| `nt_render_job.gd` | `NtRenderJob`: the tracker: plays one pattern into memory, six ticks a row |
| `nt_voice.gd`, `nt_drum_voice.gd`, `nt_sample.gd` | Make the samples from the instruments |
| `nt_motion.gd` | `NtMotion`: the wobble, the mouth and the bite of an instrument, worked out as the pattern is played, so that they keep time at any pitch |
| `nt_score.gd`, `nt_track.gd` | `NtScore`: the node that follows the action in a game. `NtTrack`: the music of one moment, for it |
| `nt_wav.gd`, `nt_wav_voice.gd` | A WAV as an instrument: finds its note, a loop and its loudness |
| `nt_ambience.gd`, `nt_ambience_layer.gd` | The values of an ambience and its layers |
| `nt_ambience_player.gd` | `NtAmbiencePlayer`: the node under `NoiseTunes` that has ambiences made, keeps them and fades between them |
| `nt_ambience_job.gd`, `nt_stretch.gd` | Make an ambience's loops: the notes, then the stretch, by [JyveStretch](https://github.com/JyveAFK/JyveStretch)'s method |
| `nt_style.gd`, `nt_patch.gd`, `nt_drum_patch.gd` | The values of a style, a synth sound and a drum |

The demo is in `demo/`: `demo.gd` runs the controls, `song_strip.gd` (`SongStrip`) draws the song's blocks, `tracker_view.gd`
(`TrackerView`) the tracker and `player_button.gd` (`PlayerButton`) the player's icons. `sound_editor.gd` (`SoundEditor`) is the screen for
your own WAVs: `sound_list.gd` (`SoundList`) remembers their lists, `sound_file.gd` (`SoundFile`) is one of them, and `sound_choice.gd`
(`SoundChoice`) is what is picked for a style. `song_editor.gd` (`SongEditor`) is the note editor: `song_draft.gd` (`SongDraft`) is the song in it and all that
can be done to it, `block_strip.gd` (`BlockStrip`) and `note_grid.gd` (`NoteGrid`) draw it, and `note_preview.gd` (`NotePreview`) plays a note as it is typed. `synth_editor.gd` (`SynthEditor`) is the synth.

Each pattern is made once and played as often as the song asks for it; jumping back to one that was let go of makes it again. It is made on a thread; in a web build without
threads it is made in slices of `fltFrameMs` a frame. If the next four bars are ever not ready, the last four repeat.

## What it costs

Measured on a cloud machine, not on a real phone or an ordinary PC:

| | Desktop | Web build without threads |
| --- | --- | --- |
| From `play()` to the first sound | 0.4 to 1.6 s | 1.4 to 5 s, longest for a song that kicks straight in |
| Making it | about 3 s of a background thread per song | about 2 ms of a frame, a third of the time or so |
| Playing it | next to nothing | 0.15 ms a frame |

An instrument that wobbles or talks costs more to make: 0.5 to 1 s of the background thread for four bars of one, against 0.1 to 0.4 s for others.

An ambience takes 3 to 6 s of a background thread, about 5 MB, and then next to nothing. It was ready 5 s after `play()` in a web build
with threads. Without threads it is made between the tune's own work, about 2 ms of a frame, and took a minute and a half.

It takes up to about 70 MB of memory. Turning `intRate` down lowers both that and the work; `bolRoom` turns off the reverb and
chorus.
