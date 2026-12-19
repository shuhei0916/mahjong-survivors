class_name Yaku
extends RefCounted
## 完成した手牌に付く役と、翻（ハン）の合計で決まる、組のバフに掛かる倍率。
## 本物の点数は最弱と最強で32倍ほど違うが、それでは役だけで勝負が決まるので、翻に比例する緩やかな倍率にしている。

## 役の名前 -> 翻と条件の説明。本物の翻数（鳴かない場合）に合わせてある
const YAKU := {
	"ツモ": {"han": 1, "condition": "完成すれば必ず付く"},
	"タンヤオ": {"han": 1, "condition": "2〜8だけ"},
	"対々和": {"han": 2, "condition": "同じ牌3枚が4つ"},
	"混一色": {"han": 3, "condition": "1種類と字牌だけ"},
	"清一色": {"han": 6, "condition": "1種類だけ"},
}
## 1翻ごとに増える倍率
const MULTIPLIER_PER_HAN := 0.2


## 付いた役を {"name", "han"} の並びで返す。完成していなければ空。
static func list(hand: TileHand) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not hand.is_complete():
		return result
	var tiles := hand.tiles
	var names: Array[String] = ["ツモ"]
	if tiles.all(_is_simple):
		names.append("タンヤオ")
	if range(TileHand.MELD_SLOTS).all(func(i: int): return MeldFinder.kind_of(hand.slot_tiles(i)) == "triplet"):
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


static func han(hand: TileHand) -> int:
	return list(hand).reduce(func(total: int, yaku: Dictionary): return total + yaku["han"], 0)


static func multiplier(hand: TileHand) -> float:
	return 1.0 + MULTIPLIER_PER_HAN * han(hand)


## 2〜8の数牌か。
static func _is_simple(tile: int) -> bool:
	var number := tile % Tile.SUIT_SIZE + 1
	return tile < Tile.HONOR_START and number >= 2 and number <= 8
