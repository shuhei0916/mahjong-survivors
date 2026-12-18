class_name Sfx
extends RefCounted
## 効果音を音声ファイルなしでその場で合成する。レトロゲーム風の短い音。
## 1つの音は「声」（波形・周波数の変化・音量・減衰）を時間をずらして重ねたもの。

const MIX_RATE := 22050
## 音の終わりで0に戻すまでの秒数（プツッという音を防ぐ）
const FADE_OUT := 0.005

## 音の名前 -> 声の並び。
## t: 鳴り始め（秒） / dur: 長さ / f: [始めの周波数, 終わりの周波数]（Hz）/ wave: sine, square, tri, saw, noise
## amp: 音量（0〜1） / decay: 減衰の時定数（秒。省くと減衰しない） / attack: 立ち上がり（秒）
const SOUNDS := {
	# ステージ
	"shoot": [
		{"t": 0.0, "dur": 0.07, "f": [1500.0, 650.0], "wave": "square", "amp": 0.1, "decay": 0.03},
	],
	"hit": [
		{"t": 0.0, "dur": 0.06, "f": [0.0, 0.0], "wave": "noise", "amp": 0.3, "decay": 0.02},
		{"t": 0.0, "dur": 0.08, "f": [240.0, 100.0], "wave": "sine", "amp": 0.45, "decay": 0.04},
	],
	"crit": [
		{"t": 0.0, "dur": 0.09, "f": [0.0, 0.0], "wave": "noise", "amp": 0.35, "decay": 0.03},
		{"t": 0.0, "dur": 0.12, "f": [320.0, 110.0], "wave": "sine", "amp": 0.55, "decay": 0.05},
		{"t": 0.0, "dur": 0.12, "f": [1200.0, 2400.0], "wave": "square", "amp": 0.12, "decay": 0.05},
	],
	"kill": [
		{"t": 0.0, "dur": 0.2, "f": [700.0, 80.0], "wave": "sine", "amp": 0.5, "decay": 0.08},
		{"t": 0.0, "dur": 0.14, "f": [0.0, 0.0], "wave": "noise", "amp": 0.25, "decay": 0.05},
	],
	"hurt": [
		{"t": 0.0, "dur": 0.28, "f": [280.0, 60.0], "wave": "saw", "amp": 0.35, "decay": 0.12},
		{"t": 0.0, "dur": 0.12, "f": [0.0, 0.0], "wave": "noise", "amp": 0.3, "decay": 0.04},
	],
	# 突進する敵の溜め（溜めの長さに合わせて音程が上がる）と、敵が弾を撃つ音
	"charge": [
		{"t": 0.0, "dur": 0.55, "f": [80.0, 240.0], "wave": "saw", "amp": 0.22, "attack": 0.15},
		{"t": 0.0, "dur": 0.55, "f": [0.0, 0.0], "wave": "noise", "amp": 0.06, "attack": 0.3},
	],
	"enemy_shoot": [
		{"t": 0.0, "dur": 0.1, "f": [520.0, 260.0], "wave": "sine", "amp": 0.35, "decay": 0.05},
		{"t": 0.0, "dur": 0.05, "f": [0.0, 0.0], "wave": "noise", "amp": 0.15, "decay": 0.015},
	],
	"pickup": [
		{"t": 0.0, "dur": 0.08, "f": [988.0, 988.0], "wave": "tri", "amp": 0.35, "decay": 0.06},
		{"t": 0.07, "dur": 0.14, "f": [1480.0, 1480.0], "wave": "tri", "amp": 0.35, "decay": 0.07},
	],	"clear": [
		{"t": 0.0, "dur": 0.12, "f": [523.0, 523.0], "wave": "square", "amp": 0.14, "decay": 0.1},
		{"t": 0.1, "dur": 0.12, "f": [659.0, 659.0], "wave": "square", "amp": 0.14, "decay": 0.1},
		{"t": 0.2, "dur": 0.12, "f": [784.0, 784.0], "wave": "square", "amp": 0.14, "decay": 0.1},
		{"t": 0.3, "dur": 0.6, "f": [1047.0, 1047.0], "wave": "square", "amp": 0.14, "decay": 0.25},
		{"t": 0.3, "dur": 0.6, "f": [523.0, 523.0], "wave": "tri", "amp": 0.3, "decay": 0.25},
	],
	"fail": [
		{"t": 0.0, "dur": 0.22, "f": [392.0, 380.0], "wave": "tri", "amp": 0.4, "decay": 0.15},
		{"t": 0.22, "dur": 0.22, "f": [311.0, 300.0], "wave": "tri", "amp": 0.4, "decay": 0.15},
		{"t": 0.44, "dur": 0.7, "f": [262.0, 220.0], "wave": "tri", "amp": 0.45, "decay": 0.3},
		{"t": 0.44, "dur": 0.7, "f": [131.0, 110.0], "wave": "saw", "amp": 0.15, "decay": 0.3},
	],
	# 画面の操作
	"equip": [
		{"t": 0.0, "dur": 0.03, "f": [0.0, 0.0], "wave": "noise", "amp": 0.3, "decay": 0.01},
		{"t": 0.0, "dur": 0.06, "f": [2200.0, 1600.0], "wave": "square", "amp": 0.08, "decay": 0.02},
		{"t": 0.02, "dur": 0.1, "f": [440.0, 400.0], "wave": "tri", "amp": 0.35, "decay": 0.04},
	],	"deny": [
		{"t": 0.0, "dur": 0.07, "f": [150.0, 140.0], "wave": "square", "amp": 0.16},
		{"t": 0.1, "dur": 0.09, "f": [150.0, 130.0], "wave": "square", "amp": 0.16},
	],	"click": [
		{"t": 0.0, "dur": 0.035, "f": [1100.0, 900.0], "wave": "tri", "amp": 0.3, "decay": 0.015},
	],
}

static var NAMES: Array = SOUNDS.keys()


## name の効果音を合成して返す。知らない名前なら null。
static func make(name: String) -> AudioStreamWAV:
	if not SOUNDS.has(name):
		return null
	var voices: Array = SOUNDS[name]
	var length := 0.0
	for voice in voices:
		length = maxf(length, voice["t"] + voice["dur"])
	var buffer := PackedFloat32Array()
	buffer.resize(ceili(length * MIX_RATE))
	# 雑音は名前で決まる乱数にし、同じ名前なら毎回同じ音にする
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	for voice in voices:
		_add_voice(buffer, voice, rng)
	var data := PackedByteArray()
	data.resize(buffer.size() * 2)
	for i in buffer.size():
		data.encode_s16(i * 2, roundi(clampf(buffer[i], -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream


static func _add_voice(buffer: PackedFloat32Array, voice: Dictionary, rng: RandomNumberGenerator) -> void:
	var start := roundi(voice["t"] * MIX_RATE)
	var count := mini(roundi(voice["dur"] * MIX_RATE), buffer.size() - start)
	var f0: float = voice["f"][0]
	var f1: float = voice["f"][1]
	var amp: float = voice["amp"]
	var decay: float = voice.get("decay", 0.0)
	var attack: float = voice.get("attack", 0.002)
	var duration: float = voice["dur"]
	var phase := 0.0
	for i in count:
		var t := i / float(MIX_RATE)
		var progress := t / duration
		# 周波数は指数的に動かすと、耳には一定の速さで音程が変わって聞こえる
		var freq := f0 * pow(f1 / f0, progress) if f0 > 0.0 and f1 > 0.0 else f0
		phase = fmod(phase + freq / MIX_RATE, 1.0)
		var envelope := amp * minf(t / attack, 1.0) * minf((duration - t) / FADE_OUT, 1.0)
		if decay > 0.0:
			envelope *= exp(-t / decay)
		buffer[start + i] += _wave(voice["wave"], phase, rng) * envelope


static func _wave(wave: String, phase: float, rng: RandomNumberGenerator) -> float:
	match wave:
		"square":
			return 1.0 if phase < 0.5 else -1.0
		"tri":
			return 4.0 * absf(phase - 0.5) - 1.0
		"saw":
			return 2.0 * phase - 1.0
		"noise":
			return rng.randf_range(-1.0, 1.0)
	return sin(phase * TAU)
