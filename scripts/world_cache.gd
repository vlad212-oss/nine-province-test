extends RefCounted
## Keeps the calculated terrain and roads between starts. They only depend on
## the world code, the Nanling habitats and the town list, so the file is reused until those change.
## Deleting it is always safe; the next start calculates the world again.
const PATH:="user://world_cache.bin"
const SOURCES:=["res://scripts/map.gd","res://assets/nanling/habitats.gd","res://scripts/towns.gd","res://scripts/world_cache.gd"]
# Everything in map.gd below this line is HUD, input and movement.
const WORLD_ENDS:="# ------------------------------------------------------------------ HUD ---"

static func fingerprint() -> String:
	var parts:=PackedStringArray([Engine.get_version_info().string])
	for source in SOURCES:
		if FileAccess.file_exists(source):
			var lines:=PackedStringArray()
			for line in FileAccess.get_file_as_string(source).get_slice(WORLD_ENDS,0).split("\n"):
				# Comments and links to other systems cannot change the ground.
				var code:=line.strip_edges()
				if code=="" or code.begins_with("#") or (code.begins_with("var ") and "preload(" in code): continue
				lines.append(line.strip_edges(false,true))
			parts.append("\n".join(lines))
		else:
			# Exported games ship compiled scripts.
			parts.append(FileAccess.get_md5(source+"c"))
	return "\n".join(parts).sha256_text()

static func read(path:=PATH) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()<80: return {}
	if file.get_pascal_string()!=fingerprint(): return {}
	# get_var stores its size first. A shorter file was cut off while saving.
	var start:=file.get_position()
	if file.get_length()<start+4 or file.get_length()<start+4+file.get_32(): return {}
	file.seek(start)
	var data=file.get_var()
	if not data is Dictionary or not data.has_all(["mesh","rows","towns","stations","levels","lines"]): return {}
	return data

static func write(data:Dictionary,path:=PATH):
	# Write beside the old file first, so a crash cannot leave half a world.
	var file:=FileAccess.open(path+".new",FileAccess.WRITE)
	if file==null: return
	file.store_pascal_string(fingerprint())
	file.store_var(data)
	var ok:=file.get_error()==OK
	file.close()
	if ok: DirAccess.rename_absolute(path+".new",path)
