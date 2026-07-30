# ferment (日本語)

> A thin Mutagen wrapper that ferments your file changes.

[English README](README.md)

[Mutagen](https://mutagen.io) は強力ですが、毎日触るには `mutagen sync ...` /
`mutagen project ...` が長く、状態確認も読みにくいです。`ferment` は次の 3 つを
1 つにまとめます。

1. **公式の Project 機能** (`mutagen.yml`) を前提にして、
   プロジェクトごとの設定をファイルに固定 — `cd && ferment up` だけになる
2. **短いサブコマンド** — `ferment up` / `down` / `st` / `flush`
3. **色付き 1 行ステータスサマリ** — 接続・同期状態・コンフリクト数を
   セッションごとに 1 行で表示。`ferment watch` でライブ更新

## なぜこの名前か

mutagen = 「mutation generator (変化を起こす因子)」。
ferment = 「ゆっくりとした変化 (発酵/醸成)」を起こすもの。
ファイルの変更を静かに発酵させ、複数のホストへ伝播させるラッパー、という命名です。

## インストール

優先順位は **curl → nix → brew** です。

### curl (最速)

```sh
curl -fsSL https://raw.githubusercontent.com/mei28/ferment/main/install.sh | sh
```

デフォルトでは `~/.local/bin/ferment` に入ります。設置先は `FERMENT_PREFIX`、
バージョン固定は `FERMENT_REF=v0.1.0` で上書きできます。

アンインストール:

```sh
curl -fsSL https://raw.githubusercontent.com/mei28/ferment/main/uninstall.sh | sh
```

確認プロンプトが出ます (`FERMENT_FORCE=1` でスキップ可)。バイナリと
install.sh が置いた補完だけを掃除し、Homebrew / nix 経由の場合は
`brew uninstall` / `nix profile remove` の案内を出すだけで触りません。

### nix

```sh
nix profile install github:mei28/ferment

# flake から:
# inputs.ferment.url = "github:mei28/ferment";
# home.packages = [ inputs.ferment.packages.${system}.default ];
```

### Homebrew

Formula はこのリポジトリ内 (`Formula/ferment.rb`) にあります。リポジトリ名が
`homebrew-...` ではないので、初回だけ tap URL を明示します。

```sh
brew tap mei28/ferment https://github.com/mei28/ferment.git
brew install ferment
```

以降は `brew update && brew upgrade` で更新されます。

**依存**: [mutagen](https://mutagen.io) 0.18+。
`ferment st` と `ferment prune` は `mutagen sync list --template` を
0.18 の API モデルに対して読みます。
それより古い daemon ではテンプレートが拒否され、`st` は mutagen の生出力に
切り替わります（`prune` はその旨を表示して失敗します）。

## 5 秒チュートリアル

```sh
cd ~/projects/myproj
ferment init             # ./mutagen.yml のひな形を生成
ferment edit             # alpha/beta を実環境に書き換える
ferment up               # 全 sync を起動
ferment st               # 1 行サマリ
ferment watch            # 2 秒おきに自動更新 (Ctrl-C で抜ける)
ferment flush            # このプロジェクトのセッションを即時 flush
ferment down             # 停止
```

## `ferment st` の読み方

```
NAME                    A   B   STATUS                CFL  PRB  ALPHA <-> BETA
myproj-code             ✓   ✓   Watching              0    0    /home/u/myproj <-> dev@host:/srv/myproj
myproj-assets           ✓   ✗   Disconnected          0    1    /home/u/myproj/assets <-> dev@host:/srv/myproj/assets
```

- **A / B**: alpha / beta の接続状態 (✓ / ✗)
- **STATUS**: 緑=待機, 黄=反映途中, 赤=異常/一時停止
- **CFL**: コンフリクト数
- **PRB**: alpha + beta の problem 合計
- 末尾: alpha と beta の URL (どこからどこへ同期しているか即わかる)

「いま sync してるのか・止まってるのか・動きっぱなしか・反映途中か・どこからどこへ」
が 1 行で全部読めます。

`st`（および `watch` / `why` / `pick`、引数なしの `flush` / `pause` / `resume` / `reset`）は、
カレントディレクトリのプロジェクトに閉じて動きます。
daemon 上の全セッションではなく、そのプロジェクトのセッションだけを表示・操作します。
プロジェクトディレクトリの外で実行すると、警告して終了します。
`flush` / `pause` / `resume` / `reset` / `why` にセッション名を明示すると、
カレントプロジェクトに関係なくそのセッションを対象にします。

## サブコマンド一覧

| コマンド | 中身 |
|---|---|
| `ferment init [name]` | `mutagen.yml` のひな形を生成 |
| `ferment up` / `start` | `mutagen project start` |
| `ferment down` / `stop` | `mutagen project terminate` |
| `ferment reload` | down → up |
| `ferment st` / `status` / `ls` | 色付き 1 行サマリ |
| `ferment watch` | 2 秒ごとに更新 |
| `ferment mon` | `mutagen sync monitor` (生ストリーム) |
| `ferment why [session]` | `mutagen sync list --long` |
| `ferment flush [session]` | flush (省略時はこのプロジェクトのセッション) |
| `ferment pause / resume / reset` | 同上 |
| `ferment prune [-n\|-y]` | ローカル側が消えたセッションを terminate |
| `ferment pick` | fzf でセッション 1 件選択 |
| `ferment edit` | `$EDITOR` で project ファイル |
| `ferment path` | project ファイルの絶対パス |
| `ferment daemon` | `mutagen daemon status` |
| `ferment completion <shell>` | `bash` / `zsh` / `fish` の補完スクリプトを出力 |

### グローバルフラグ

- `-v`, `--verbose` — 実行する `mutagen` のコマンドラインを 1 行だけ
  先に表示します。サブコマンドの前後どちらでも置けます。

  ```sh
  ferment -v flush
  ferment flush --verbose
  ```

  出力例:

  ```
  $ mutagen sync flush --label-selector io.mutagen.project=proj_abc123…
  ✓ flush this project's sessions
  ```

## git worktree

worktree の中でリポジトリの `mutagen.yml` をそのまま使うと、メインの worktree と
セッション名も beta のパスも衝突します。
そこで `ferment up` は、メイン worktree の `mutagen.yml` から
その worktree 専用の project ファイルを生成し、worktree 内に書き出します。
セッション名と beta の URL には、ブランチ名（`/` は `-` に正規化）が
サフィックスとして付きます。

```
メイン worktree   proj-code         .  <->  dev@host:/srv/proj
worktree feat/a   proj-code-feat-a  .  <->  dev@host:/srv/proj-feat-a
```

worktree ごとに別のリモートディレクトリへ同期されます。
同期されるのは `up` を実行した worktree だけです。

`alpha` は書き換えません。
生成先が worktree のルートなので、`.` はその worktree を指したままになります。
ベースの `mutagen.yml` も変更しません。

生成は `up` のたびに行うので、ベース側の変更はそのまま反映されます。
自分で書いた project ファイル（ベースのコピーでもなく、`# ferment:worktree`
マーカーも持たないもの）はそのまま使われます。
`mutagen.yml` を git 管理している場合は、`.gitignore` に入れるか、
worktree が dirty になることを見込んでください。

`ferment down` を実行しないまま worktree を削除すると、セッションだけが残ります。
それを terminate するための project ファイルはディレクトリごと消えています。
`ferment prune` は、この取り残されたセッションだけを見つけて terminate します。

```sh
ferment prune -n     # 一覧を出すだけ
ferment prune        # 一覧を出して確認を取ってから terminate
ferment prune -y     # 確認なし（スクリプトや worktree 削除フック向け）
```

孤児と判定するのは、ローカルであることと、実際に消えていることの両方が
確認できたエンドポイントだけです。
リモート側が到達不能な理由はいくらでもあるので、リモートには手を出しません。

`prune` は他のコマンドと違ってカレントプロジェクトに閉じません。
探す対象が「project ファイルごと消えたディレクトリのセッション」なので、
プロジェクトを特定する手がかり自体が残っていないからです。

新しい worktree のリモートディレクトリは、親ディレクトリがあれば mutagen が作ります。
親が無ければ、一度だけ ssh で作ってください。

## シェル補完

`ferment` は bash / zsh / fish の補完スクリプトを内蔵しています。
インストーラが自動で配置しますが、後から差し替えるときは:

```sh
# bash
ferment completion bash > ~/.local/share/bash-completion/completions/ferment

# zsh — $fpath 配下に置いて compinit を再実行
ferment completion zsh > "${fpath[1]}/_ferment"

# fish
ferment completion fish > ~/.config/fish/completions/ferment.fish
```

補完されるもの: サブコマンド、`-v` / `--help` / `--version` などの
グローバルフラグ、`ferment completion` の引数 (`bash` / `zsh` / `fish`)、
`flush` / `pause` / `resume` / `reset` / `mon` / `why` でのセッション名
(mutagen が稼働中であれば動的に取得)。

## direnv 連携

```sh
# プロジェクトの .envrc
if [ -f mutagen.yml ]; then
  ferment up 2>/dev/null || true
fi
```

`direnv allow` してから `cd` で自動 up。**自動 down はオススメしません**
(cd で抜けるたびに sync が止まると事故るため)。停止は明示的に `ferment down`。

## 開発

```sh
just                     # レシピ一覧
just lint                # bash -n + shellcheck
just test                # bats による統合テスト
just smoke               # スタブ環境で動作確認
just regen-completions   # bin/ferment 内の補完を completions/ に書き出す
just release-prep        # リリース手順の表示
```

`completions/` 配下のファイルは生成物です。補完ロジックを直すときは
`bin/ferment` の `cmd_completion` 内の heredoc を編集し、
`just regen-completions` で再生成してください。

## ライセンス

MIT
