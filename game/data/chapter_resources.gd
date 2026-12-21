extends RefCounted

const ROOT := "res://content/chapters"


# ResourceLoader lists original resource names even when the PCK contains remaps.
static func paths(category: String) -> PackedStringArray:
	var result := PackedStringArray()
	for chapter: String in DirAccess.get_directories_at(ROOT):
		var folder := ROOT.path_join(chapter).path_join(category)
		if DirAccess.dir_exists_absolute(folder):
			_collect(folder, result)
	result.sort()
	return result


static func _collect(folder: String, result: PackedStringArray) -> void:
	for entry: String in ResourceLoader.list_directory(folder):
		var path := folder.path_join(entry)
		if entry.ends_with("/"):
			_collect(path, result)
		elif entry.get_extension() == "tres":
			result.append(path)
