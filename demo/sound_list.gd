class_name SoundList
extends RefCounted
## The WAVs the user has added for each type of sound, remembered between runs. Only where the files are is kept, in the user's own data folder, so
## nothing goes into the project.

const STR_FILE: String = "user://sound_lists.cfg"
const STR_SECTION: String = "sounds"
## The types are NtStyle.Slot, and after those the ambience.
const INT_AMBIENCE: int = 12
const INT_TYPES: int = 13
const STR_TYPES: Array[String] = ["Bass", "Pad", "Arp", "Lead", "Bell", "Kick", "Snare", "Hat", "Open Hat", "Clap", "Tom", "Crash", "Ambience"]

## By type: an array of SoundFiles.
var arrLists: Array[Array] = []
var strFile: String = STR_FILE
## The rate that was last set on any of them.
var intLastRate: int = 0


func _init(strNewFile: String = STR_FILE) -> void:
	strFile = strNewFile
	for intType: int in INT_TYPES:
		arrLists.append([])
	_read()


func has(intType: int, strPath: String) -> bool:
	for objSound: SoundFile in arrLists[intType]:
		if objSound.strPath == strPath:
			return true
	return false


## A new one gets the rate of the last on its list, or the one last set on any list, as they mostly come from the same place.
func add(intType: int, objNew: SoundFile) -> void:
	objNew.intRate = intLastRate if arrLists[intType].is_empty() else (arrLists[intType].back() as SoundFile).intRate
	arrLists[intType].append(objNew)
	save()


func remove(intType: int, objOld: SoundFile) -> void:
	arrLists[intType].erase(objOld)
	save()


func save() -> void:
	var cfgOut: ConfigFile = ConfigFile.new()
	for intType: int in INT_TYPES:
		var arrOut: Array[Dictionary] = []
		for objSound: SoundFile in arrLists[intType]:
			arrOut.append({"path": objSound.strPath, "rate": objSound.intRate, "stretch": objSound.fltStretch})
		cfgOut.set_value(STR_SECTION, _key(intType), arrOut)
	cfgOut.set_value(STR_SECTION, "last_rate", intLastRate)
	var intError: Error = cfgOut.save(strFile)
	if intError != OK:
		push_warning("The WAV lists could not be saved: %s" % error_string(intError))


func _read() -> void:
	var cfgIn: ConfigFile = ConfigFile.new()
	if not FileAccess.file_exists(strFile) or cfgIn.load(strFile) != OK:
		return
	intLastRate = int(cfgIn.get_value(STR_SECTION, "last_rate", 0))
	for intType: int in INT_TYPES:
		for dicSound: Dictionary in cfgIn.get_value(STR_SECTION, _key(intType), []):
			var objSound: SoundFile = SoundFile.from_path(str(dicSound.get("path", "")))
			objSound.intRate = int(dicSound.get("rate", 0))
			objSound.fltStretch = float(dicSound.get("stretch", SoundFile.FLT_STRETCH))
			arrLists[intType].append(objSound)


func _key(intType: int) -> String:
	return STR_TYPES[intType].to_snake_case()
