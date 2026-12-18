class_name Tile
extends RefCounted
## 麻雀牌の種類を 0〜33 の番号で表す。
## 0〜8: 萬子1〜9 / 9〜17: 筒子1〜9 / 18〜26: 索子1〜9 / 27〜33: 字牌（東南西北白發中）

const KINDS := 34
const SUIT_SIZE := 9
## この番号以降は字牌
const HONOR_START := 27
## 表記の文字 -> その種類の最初の番号
const SUIT_STARTS := {"m": 0, "p": 9, "s": 18, "z": HONOR_START}

const SUIT_LABELS := {"m": "萬", "p": "筒", "s": "索"}
const HONOR_LABELS: Array[String] = ["東", "南", "西", "北", "白", "發", "中"]


## 「123m456p789s11z」のような表記（m=萬子 p=筒子 s=索子 z=字牌）を牌の番号の並びにする。
static func parse(text: String) -> Array[int]:
	var tiles: Array[int] = []
	var digits: Array[int] = []
	for character in text:
		if SUIT_STARTS.has(character):
			for digit in digits:
				tiles.append(SUIT_STARTS[character] + digit - 1)
			digits.clear()
		else:
			digits.append(character.to_int())
	return tiles


## 牌の種類を表す文字（m / p / s / z）。
static func suit(tile: int) -> String:
	return "mpsz"[mini(tile / SUIT_SIZE, 3)]


## 「3萬」「東」のような名前。
static func label(tile: int) -> String:
	if tile >= HONOR_START:
		return HONOR_LABELS[tile - HONOR_START]
	return "%d%s" % [tile % SUIT_SIZE + 1, SUIT_LABELS[suit(tile)]]


## tile から始まる連番（tile, tile+1, tile+2）が作れるか。字牌と、種類をまたぐ並びは連番にならない。
static func can_start_run(tile: int) -> bool:
	return tile < HONOR_START and tile % SUIT_SIZE <= SUIT_SIZE - 3


## 牌の番号ごとの枚数。
static func counts(tiles: Array[int]) -> Array[int]:
	var result: Array[int] = []
	result.resize(KINDS)
	result.fill(0)
	for tile in tiles:
		result[tile] += 1
	return result
