extends RefCounted
## Writes a save so that a crash cannot lose it: a new file first, then a swap.
## The save before it stays with ".old" at the end, for when the newest is damaged.

static func write(cfg:ConfigFile,path:String) -> bool:
	if cfg.save(path+".new")!=OK: return false
	if FileAccess.file_exists(path): DirAccess.rename_absolute(path,path+".old")
	return DirAccess.rename_absolute(path+".new",path)==OK

## Returns null if no copy holds this value.
static func read(path:String,section:String,key:String) -> ConfigFile:
	for file in [path,path+".old"]:
		var cfg:=ConfigFile.new()
		if cfg.load(file)==OK and cfg.has_section_key(section,key): return cfg
	return null

static func erase(path:String):
	for end in ["",".old",".new"]: DirAccess.remove_absolute(path+end)
