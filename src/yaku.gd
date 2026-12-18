class_name Yaku
extends RefCounted
## 完成した手牌に付く役と、翻（ハン）の合計で決まる倍率。
## 本物の点数は最弱と最強で32倍ほど違うが、それでは役だけで勝負が決まるので、翻に比例する緩やかな倍率にしている。

## 役の名前 -> 翻と条件の説明。本物の翻数（鳴かない場合）に合わせてある
const YAKU := {
	"ツモ": {"han": 1, "condition": "完成すれば必ず付く"},
	"タンヤオ": {"han": 1, "condition": "2〜8だけ"},
	"対々和": {"han": 2, "condition": "同じ牌3枚が4つ"},
	"七対子": {"han": 2, "condition": "違うペア7組"},
	"混一色": {"han": 3, "condition": "1種類と字牌だけ"},
	"清一色": {"han": 6, "condition": "1種類だけ"},
}
## 1翻ごとに増える倍率
const MULTIPLIER_PER_HAN := 0.2


## 付いた役を {"name", "han"} の並びで返す。完成していなければ空。
static func list(tiles: Array[int]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not HandJudge.is_complete(tiles):
		return result
	var names: Array[String] = ["ツモ"]
	if tiles.all(_is_simple):
		names.append("タンヤオ")
	if is_seven_pairs(tiles):
		names.append("七対子")
	elif MeldFinder.find(tiles)["melds"].all(func(m: Dictionary): return m["kind"] == "triplet"):
		names.append("対々和")
	var suits := {}
	for tile in tiles:
		suits[Tile.suit(tile)] = true
	if suits.size() == 1 and not suits.has("z"):
		names.append("清一色")
	elif suits.size() == 2 and suits.has("z"):
		names.append("混一色")
	for name in names:
		result.append({"name": name, "han": YAKU[name]["han"]})
	return result


static func han(tiles: Array[int]) -> int:
	return list(tiles).reduce(func(total: int, yaku: Dictionary): return total + yaku["han"], 0)


static func multiplier(tiles: Array[int]) -> float:
	return 1.0 + MULTIPLIER_PER_HAN * han(tiles)


## ペア7組としてだけ完成しているか。3枚組4つとペアにも分けられる手は、本物と同じくそちらとして扱う。
static func is_seven_pairs(tiles: Array[int]) -> bool:
	return HandJudge.is_complete(tiles) and MeldFinder.find(tiles)["melds"].size() < 4


## 2〜8の数牌か。
static func _is_simple(tile: int) -> bool:
	var number := tile % Tile.SUIT_SIZE + 1
	return tile < Tile.HONOR_START and number >= 2 and number <= 8
