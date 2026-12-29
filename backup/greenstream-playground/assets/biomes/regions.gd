extends RefCounted
## Stable IDs shared by settlement meshes and map generation.
enum Region { ZHONGZHOU, CANGJIANG, DONGHAI, NANLING, XICHUAN, XISHA, BEIYUAN, XUEBEI, HEDONG }
const FOLDERS := ["zhongzhou","cangjiang","donghai","nanling","xichuan","xisha","beiyuan","xuebei","hedong"]
const GRASS := [0x8e994d,0x608346,0x87946b,0x416b35,0x919448,0xc8a267,0xada456,0xbacbd3,0x85613b]
const RAIL := [0x713b24,0x48532d,0x645249,0x4c331d,0x822e26,0x885631,0x57452e,0x423e46,0x343338]
const TRIM := [0xd4a048,0xc4a865,0xd4be9e,0x82a34a,0xe5af55,0xd19356,0x528490,0xd8e6e9,0x88868b]
const TREE_COUNT := [52,58,43,82,55,17,22,65,41]
const TUFT_COUNT := [165,150,105,173,145,42,235,65,96]

static func path(index:int, file:String) -> String:
	return "biomes/%s/%s.png" % [FOLDERS[index],file]

static func pigment(rgb:int) -> Color:
	return Color.hex((rgb << 8) | 255)
