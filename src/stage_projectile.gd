class_name StageProjectile
extends RefCounted
## 弾。プレイヤーの弾はまっすぐ飛んで最初に触れた敵に当たり、敵の弾はプレイヤーに当たる。

var position: Vector2
## 速度（ピクセル/秒）
var velocity: Vector2
## これまでに飛んだ距離
var traveled := 0.0
## この距離まで飛ぶと消える
var max_distance := INF
## あと何体の敵を貫けるか。0 の状態で敵に当たると消える
var pierce_left := 0
## プレイヤーの弾の威力（攻撃力に掛ける倍率）と、撃った武器の牌の種類（色分け用）
var power := 1.0
var suit := ""
## 撃った武器のバフ（当たったときのダメージの計算に使う）
var effects: Array = []
## 敵の弾が当たったときの攻撃力
var damage := 0.0
## すでに当たった敵。貫通した後に同じ敵へ二度当たらないようにする
var hit_enemies: Array[StageEnemy] = []


func _init(p_position: Vector2, p_velocity: Vector2) -> void:
	position = p_position
	velocity = p_velocity
