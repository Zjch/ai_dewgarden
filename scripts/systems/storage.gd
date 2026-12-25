extends RefCounted

var path := "user://garden_v1.bin"
var enabled := true

func read_data() -> Dictionary:
	if not enabled or not FileAccess.file_exists(path): return {}
	var file := FileAccess.open(path,FileAccess.READ)
	if not file: return {}
	var data = file.get_var(false)
	file.close()
	if not data is Dictionary or data.get("format")!=1: return {}
	if not data.has_all(["prefs","records","totals","speed","session"]): return {}
	if not data.prefs is Dictionary or not data.totals is Dictionary or not data.session is Dictionary: return {}
	if not data.records is Array or data.records.size()!=3: return {}
	return data

func write_data(data: Dictionary) -> bool:
	if not enabled: return true
	data.format=1
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file: return false
	file.store_var(data)
	file.flush()
	var ok := file.get_error()==OK
	file.close()
	if not ok: return false
	return DirAccess.rename_absolute(path+".tmp",path)==OK
