# mahjong-survivors

麻雀要素のヴァンサバライクゲームを開発します。（Godot 4.7）

敵が落とした牌を集め、戦闘の合間に手牌を整えて強くなる、Brotato 風の戦闘ゲームです（戦闘のひな型は `all-about-skill-tree` から移植）。

## 遊び方

- WASD／矢印キーで移動、攻撃は自動。制限時間まで生き延びればクリア
- 敵を倒すと牌が落ちる。近づくと拾い、残りはクリアしたときにすべて拾う
- ランの始めに13枚の手牌が、ばらばらの順で配られる。戦闘の合間に、拾った牌をクリックして手牌に取り、手牌の牌をクリックして捨てる。ドラッグで重ねると入れ替わる。牌にカーソルを重ねると武器の説明が出る
- 取っている間は手牌が13枚を超えてよい。捨てた跡には右端の牌が入る。捨て牌は、次へ進むまではクリックで戻せる
- 手牌を13枚（完成していれば14枚）にすると次のステージに進める。残した牌と捨て牌はなくなる
- 手牌の3枚ずつが1つの武器になり、それぞれ別々に撃つ。萬子は遅いが一発が重く、筒子は近くに3発まとめて撃ち、索子は軽いが速く、字牌は遠くまで貫く（混ざっていれば多い種類）。ばらばらの3枚ではとても弱く、同じ種類の連番（左から小さい順に並べる）ならはっきり強く、同じ牌3枚ならさらに強い
- 戦闘中は画面の下の中央に手牌を表示する。枠の下のバーは次に撃つまでの溜まり具合で、撃つと枠が光る
- 武器4つが組になり、ペアも揃うと完成で、役の翻の合計に応じて全部の武器の威力に倍率が掛かる（1翻ごとに +0.2倍）
- 10ステージで1回のランが完走。力尽きるとステージ1からやり直し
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
| `src/tile_wall.gd` / `src/tile_hand.gd` / `src/stage_drop.gd` | 牌の山、手牌と拾った牌と捨て牌、地面に落ちた牌 |
| `src/meld_finder.gd` / `src/hand_weapons.gd` | 3枚組を見分け、手牌を武器に変える |
| `src/yaku.gd` | 役と、翻で決まる倍率 |
| `src/hand_view.gd`（`tile_view.gd` / `tile_face.gd`） | 戦闘の合間の手牌の画面と、牌の絵柄 |
| `src/stats.gd` / `src/stat_panel.gd` | ステータスの計算と一覧表示 |
| `src/player_level.gd` / `src/stage_route.gd` | レベルとEXP、ランの道のり |
| `src/sfx.gd` / `src/sound_player.gd` | 効果音の合成と再生 |
| `test/unit/` | GUT のテスト |
| `tools/` | テスト実行・シーンツリーの出力・スクショのスクリプト |

## 素材

- `assets/tiles/` の牌の絵柄: [FluffyStuff/riichi-mahjong-tiles](https://github.com/FluffyStuff/riichi-mahjong-tiles)（CC0、パブリックドメイン）。小さくしても見分けやすいよう、筒子の紺と索子・發の緑を明るくしている
