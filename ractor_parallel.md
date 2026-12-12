# Ractorをもっと手軽に — Rubyの並列実行構文の拡張

**RHC / Ruby language extension**  
Ruby 4.1.0dev + Prism | 2026-12-12

Rubyの並列実行を、Ractorの直接操作から `async` / `await`、そして `parallel` ブロックへ。

- RactorによるCPU並列実行をもっと手軽に使いたい。
- `async` / `await` でタスクの生成と結果取得を簡潔に記述したい。
- `parallel` でブロック内の並列実行を処理系に任せたい。

## 1. 背景と動機

Ractorを使うことでCPU並列実行が可能になる。しかし、Ractorの生成、引数の受け渡し、結果の取得と同期をプログラマが明示的に記述する必要がある。

### オリジナルのRuby

```ruby
# 通常の calc(n) を想定
a = Ractor.new(100) { |n|
  calc(n)
}
b = Ractor.new(200) { |n|
  calc(n)
}

puts a.value + b.value
```

**Ractorの分離モデルを維持したまま、記述の負担を減らす。**

## 2. async / awaitによる並列実行

```ruby
require_relative 'async'

async def calc(n)
  (1..n).sum
end

a = calc(100)
b = calc(200)

puts await a + await b  # 25150
```

- `async def`：メソッド呼び出し時にRactorを生成し、Futureを返す。
- `await`：計算結果が得られるまで待機する。単項演算子として優先順位を設定する。

タスクの起動と同期を明示的に分離する。`async def` はRubyのメタプログラミングで実装し、`await` の構文はPrismを拡張して実現する。

## 3. async式と自由変数の自動キャプチャ

非同期実行のためにメソッド定義を変更する必要もなくす。

```ruby
require_relative 'async'

x = 10
array = [1, 2, 3]

a = async array.map { |i| i * x }
x = 100

p await a  # [10, 20, 30]
```

### AST変換のイメージ

```ruby
a = async(array, x) { |array, x|
  array.map { |i| i * x }
}
```

自由変数を抽出し、Ractorへの引数に変換する（クロージャ変換）。

- タスク生成時に変数の値をキャプチャする。
- 共有不可能な値はRactorへの転送時にコピーされる。
- キャプチャした変数への代入やコピーされたオブジェクトの変更は外側に反映しない。
- ネストしたブロック、シャドーイング、単純・複合・条件付き代入、多重代入にも対応する（実装対象の構文に限る）。

## 4. parallelブロックによる暗黙的な並列実行

プログラマは並列化する範囲だけを指定する。

```ruby
require_relative 'async'

# calc は通常のRubyメソッド
a = b = nil

parallel do
  a = calc(100)
  b = calc(200)
end

puts a + b
```

```mermaid
flowchart TD
    P[parallel] --> A["Ractor A: calc(100)"]
    P --> B["Ractor B: calc(200)"]
    A --> J[暗黙的な同期]
    B --> J
    J --> W["結果を a, b に書き戻す"]
```

- 各代入文の右辺を独立したRactorで実行する。
- タスクの生成、引数転送、同期、結果の書き戻しを処理系に任せる。
- メソッドを `async def` で定義する必要はない。
- 現在は独立した代入文のみを対象とし、代入先の変数を事前に定義する。

## 5. 処理系の実装構成

既存のRuby実行基盤を可能な限り再利用する。

```mermaid
flowchart TD
    S[拡張Rubyソースコード] --> P["Prism: 構文解析・AST変換"]
    P --> C["既存AST / Compiler / YARV"]
    C --> L["async.rb: Future・タスク管理"]
    L --> R[既存Ractor]
```

| 実装箇所 | 役割 |
| --- | --- |
| Prism | 演算子の優先順位、遅延評価、自由変数解析、クロージャ変換、fork/joinへの展開 |
| `async.rb` | `async def`、Future、Ractorの生成・同期、結果取得 |
| 既存のCompiler / YARV / Ractor | 既存ASTのコンパイル、実行、オブジェクトの分離と転送（変更なし） |

### parallelのAST変換例（概念）

```ruby
a, b = __rhc_parallel_join(
  async { calc(100) },
  async { calc(200) }
)
```

現在は実行時ライブラリを読み込むために `require_relative 'async'` が必要。

ベース：Ruby 4.1.0dev / master `ff1d0a17f8`（2026-12-11）。

## 6. テスト結果と並列実行性能

RAW依存関係解析の実装前（2026-12-12）の実行結果。

```text
52 tests, 55 assertions, 0 failures, 0 errors
100% passed
```

CPU負荷のある同一計算を2回実行した場合の性能を比較する。各タスクでは0から99,999,999までの整数の二乗和を計算した。

| 実行方式 | 実行時間 |
| --- | ---: |
| 逐次実行 | 11.491 s |
| `parallel` ブロック | 5.228 s |
| **高速化率** | **2.20×** |

```text
Sequential  ████████████████████  11.491 s
Parallel    █████████              5.228 s
```

計算結果は両方式で一致した。高速化率は単発測定に基づく値であり、CPUの動作周波数などの測定条件は統制していない。2並列で2倍を超えた理由の特定には追加の性能評価が必要である。

## 7. 今後の依存関係解析とスケジューリング

次の実装目標は、依存関係を持つ代入文の自動スケジューリングである。

```ruby
# 今後の実装目標（RAW依存関係）
a = b = c = nil

parallel do
  a = calc(100)
  b = calc(200)
  c = a + b
end

puts c
```

```mermaid
flowchart TD
    subgraph S0[Stage 0]
        direction LR
        A["a = calc(100)"]
        B["b = calc(200)"]
    end
    A --> J[Barrier]
    B --> J
    J --> C
    subgraph S1[Stage 1]
        C["c = a + b"]
    end
```

- RAW（Read After Write）依存関係の解析と静的スケジューリング
- WAR（Write After Read）、WAW（Write After Write）依存関係への対応
- 依存関係グラフ（DAG）に基づくスケジューリング
- メソッドの副作用や例外発生時の同期保証の検討

**プログラマが並列化の対象範囲を指定し、処理系が依存関係解析とスケジューリングを担う。**
