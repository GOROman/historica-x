# HISTORICA X（ヒストリカX）

ModRetro Chromatic / Game Boy Color向けの縦スクロールシューティング。渓谷、デルタ、夕闇の3区間を抜けて、空中要塞を撃破してください。ゲーム本体とピクセルデータはSM83アセンブリで書いています。

## 遊ぶ

[historica-x.gbc](./historica-x.gbc?raw=true) をダウンロードし、Game Boy Color対応のエミュレーターで開いてください。ROMは32 KiBです。

| ボタン | 操作 |
| --- | --- |
| 十字キー | 移動 |
| A | 対空ショット。長押しで連射 |
| B | 照準の位置に対地ボムを投下 |
| START | 開始、ポーズ、再開、リトライ |

空中機は100点、地上砲台は250点、空中要塞は1,000点です。

## ビルド

[RGBDS v0.9.4](https://github.com/gbdev/rgbds/releases/tag/v0.9.4) の `rgbasm`、`rgblink`、`rgbfix` を使います。

```sh
make
```

生成先は `build/historica-x.gbc` です。ゲーム本体は `main.asm`、スプライト、地形、タイトル画面は `art.asm` にあります。RGBDS v0.9.4では、`LDH` のI/Oアドレス表記に関する警告が出ます。

この版では敵弾の移動速度を従来の半分に調整しました。PyBoy 2.7.0のCGBモードで、移動、射撃、対地ボム、ポーズと再開、ボス撃破、クリア後の再スタートを確認しています。

## English

HISTORICA X is a vertical shooter for ModRetro Chromatic and Game Boy Color. Download [historica-x.gbc](./historica-x.gbc?raw=true) and open it in a Game Boy Color emulator. Use the D-pad to move, hold A to fire, press B to bomb the ground at the reticle, and press START to begin or pause. Build with RGBDS v0.9.4 and `make`.
