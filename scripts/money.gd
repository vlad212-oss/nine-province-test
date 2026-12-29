extends RefCounted
## All money is one whole number of copper. This file only splits it into the
## coins and spirit stones of the lore. Largest first: [name, short name, worth].
const UNITS := [
	["peak stone","peak",10_000_000_000_000],
	["high stone","high",100_000_000_000],
	["middle stone","mid",1_000_000_000],
	["low stone","low",10_000_000],
	["gold","g",100_000],
	["silver","s",1_000],
	["copper","c",1],
]
const SILVER := 1_000
const GOLD := 100_000
const LOW := 10_000_000
const MIDDLE := 1_000_000_000
const HIGH := 100_000_000_000

## The largest units that are not zero, as [unit, amount].
static func split(copper:int,most:int) -> Array:
	var parts:=[]
	for unit in UNITS:
		if copper>=unit[2] and parts.size()<most: parts.append([unit,copper/unit[2]])
		copper%=int(unit[2])
	return parts

## "2 silver 300 copper"
static func text(copper:int,most:=4) -> String:
	var words:=PackedStringArray()
	for part in split(copper,most):
		var plural:String="s" if part[1]>1 and part[0][0].ends_with("stone") else ""
		words.append("%d %s%s"%[part[1],part[0][0],plural])
	return "no money" if words.is_empty() else "  ".join(words)

## "2s 300c", for narrow columns
static func short(copper:int,most:=2) -> String:
	var words:=PackedStringArray()
	for part in split(copper,most):
		words.append(("%d%s" if part[0][1].length()==1 else "%d %s")%[part[1],part[0][1]])
	return "0c" if words.is_empty() else " ".join(words)
