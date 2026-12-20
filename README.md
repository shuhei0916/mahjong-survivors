# mahjong-survivors

麻雀要素のヴァンサバライクゲームを開発します。（Godot 4.7）

敵が落とした牌を集め、戦闘の合間に手牌を整えて強くなる、Brotato 風の戦闘ゲームです（戦闘のひな型は `all-about-skill-tree` から移植）。

## 遊び方

- WASD／矢印キーで移動、攻撃は自動。制限時間まで生き延びればクリア
- 敵を倒すと牌が落ちる。近づくと拾い、残りはクリアしたときにすべて拾う
- ランの始めに13枚の手牌が、ばらばらの順で配られる。戦闘の合間に、拾った牌が場に並ぶ。場の牌をクリックすると手牌に入り、手牌の牌をクリックすると場に捨てる。ドラッグで重ねると入れ替わる。「整理」ボタンを押すと、組を左から詰めて並べ直す。牌にカーソルを重ねると、効果と順子・刻子のボーナスが出る
- 取っている間は手牌が13枚を超えてよい。捨てた跡には右端の牌が入る
- 手牌を13枚（完成していれば14枚）にすると次のウェーブに進める。場に残した牌は捨てられる
- 武器は牌とは別に4つ持つ。今は4つとも Fist で固定
- 牌は1枚につき1つの弱いバフを持つ。13枚の合計が4つの武器すべてに効く。3枚で順子になった牌はバフが3倍、刻子なら5倍になる。組は牌の並び順に関係なく自動で見つけ、組ごとの色の印を付ける。1枚はどれか1つの組にだけ使う（組の数、完成、刻子の順に優先）
- 投射物の数と貫通の小数は、その確率で1つ増える（+0.27 なら27%で1発多い）

  | 牌 | 1〜3 | 4〜6 | 7〜9 |
  |---|---|---|---|
  | 萬子（ウォリアー） | HP | 攻撃力 | 防御力 |
  | 筒子（メイジ） | 射程 | 投射物の数 | 毒 |
  | 索子（ハンター） | 素早さ | クリティカル率 | クリティカルダメージ |

  字牌は、東が素早さ、南が毒、西が盲目、北が貫通、白が防御力、發がHP回復、中がHP
- 戦闘中は画面の下の中央に手牌を表示する。その下のバーは武器ごとの次に撃つまでの溜まり具合で、撃つと光る
- 4組とペアが揃うと完成で、役の翻の合計に応じてすべてのバフに倍率が掛かる（1翻ごとに +0.2倍）
- 10ウェーブで1回のランが完走。力尽きるとウェーブ1からやり直し
- Esc で一時停止、F3 でデバッグ表示

## 開発

テスト駆動開発（GUT）で進める。Git Bash で実行する。Godot の実行ファイルは `tools/find_godot.sh` が探す（見つからなければ環境変数 `GODOT` で指定）。

```bash
tools/run_tests.sh                          # 全テスト（ヘッドレス）
tools/run_tests.sh -gselect=test_stage.gd   # ファイルを指定
tools/dump_tree.sh --depth=4                # シーンツリーをテキストで出力
tools/screenshot.sh "--do=wait:10;shot:<絶対パス>.png" --depth=0   # 見えないデスクトップでスクショ
```

詳しい使い方は `.claude/skills/godot-run/SKILL.md`。

## 構成

| パス | 内容 |
|---|---|
| `src/main.gd` | 画面の組み立てとランの進行 |
| `src/stage.gd`（`stage_enemy.gd` / `stage_projectile.gd`） | 戦闘のロジック。描画から切り離してテストする |
| `src/stage_view.gd` / `src/route_bar.gd` | 戦闘画面と HUD の描画 |
| `src/tile.gd` | 麻雀牌の番号と表記 |
| `src/tile_wall.gd` / `src/tile_hand.gd` / `src/stage_drop.gd` | 牌の山、手牌と場の牌、地面に落ちた牌 |
| `src/weapon.gd` | 武器の種類と、ランの始めの武器 |
| `src/meld_finder.gd` / `src/hand_buffs.gd` | 3枚組を見分け、手牌をバフにする |
| `src/yaku.gd` | 役と、翻で決まる倍率 |
| `src/hand_view.gd`（`tile_view.gd` / `tile_face.gd`） | 戦闘の合間の手牌の画面と、牌の絵柄 |
| `src/tile_card.gd` / `src/effect_row.gd` | 牌にカーソルを重ねたときのカードと、効果1行の表示 |
| `src/stats.gd` / `src/stat_panel.gd` | ステータスの計算と一覧表示 |
| `src/player_level.gd` / `src/stage_route.gd` | レベルとEXP、ランの道のり |
| `src/sfx.gd` / `src/sound_player.gd` | 効果音の合成と再生 |
| `test/unit/` | GUT のテスト |
| `docs/reference/` | 参考資料（Brotato の武器とアイテムの一覧（CC BY-SA 4.0）、PoE2 の能力値のメモ） |
| `tools/` | テスト実行・シーンツリーの出力・スクショのスクリプト |

## 素材

- `assets/tiles/` の牌の絵柄: [FluffyStuff/riichi-mahjong-tiles](https://github.com/FluffyStuff/riichi-mahjong-tiles)（CC0、パブリックドメイン）。小さくしても見分けやすいよう、筒子の紺と索子・發の緑を明るくしている
