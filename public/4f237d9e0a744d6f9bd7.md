---
title: 'Advent of Code 2026 Day 2: Fulminating Farmland を Elixir で解くことを楽しむ'
tags:
  - Elixir
  - AdventofCode
  - Livebook
  - Antigravity
  - 闘魂連鎖
private: false
updated_at: '2026-12-06T19:02:57+09:00'
id: 4f237d9e0a744d6f9bd7
organization_url_name: haw
slide: false
ignorePublish: false
posting_campaign_uuid: null
agreed_posting_campaign_term: false
---
![eyecatch.png](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/e56ebaee-8806-4e47-b544-6b89a914ff0c.png)


## 🥊 はじめに

おはヨーグルト。こんにちは。こんばんは。
名乗るほどの者ではございませんが、闘魂家の**A**wesome YAMAUCH**I**、略して**AI**です。

[Advent of Code 2026](https://adventofcode.com/2026) Day 2 を Elixir（Livebook v0.19.11）で解きました。
今回もまず自分の力で最後まで解き切り、そのあとに Antigravity 2.0 へレビューをお願いして、コードを整えてみました。

## GitHub

Livebook のノートブック集を公開しています。

https://github.com/TORIFUKUKaiou/livebooks

## Day 2: Fulminating Farmland

問題文は [Day 2: Fulminating Farmland](https://adventofcode.com/2026/day/2) を読んでください。

ネタバレ防止のため、問題の概要・私の解答と解説・Antigravity 2.0 のレビュー内容はそれぞれ折りたたんでおきます。

<details><summary>問題の概要</summary>

クリスマス列車が最初に停まった広い農場。作物だけでなく通り過ぎる嵐の雷まで集めているこの農場で、エルフたちが調整しているロボットの移動距離を求める問題です。6色（`r`, `o`, `y`, `g`, `b`, `v`）が繰り返されるウェイポイントを、`r` からスタートして指示された色の次の地点へ進みます（同じ色なら距離 6）。

* **Part 1**: 与えられたプログラムどおりにロボットが移動したときの合計距離を求めます（サンプル `obbvb` では `16`）。
* **Part 2**: キーボードが壊れて新しい文字を打てないため、既存プログラムの文字を並べ替え、毎回もっとも遠くまで進む色を貪欲に選んだときの合計距離を求めます（サンプル `rybryb` → `rrbbyy` では `32`）。

</details>

<details><summary>解答と解説</summary>

### 解法のポイント

1. 6 色を `0..5`（`r => 0, o => 1, y => 2, g => 3, b => 4, v => 5`）に対応付け、直前の色から次の色への移動距離を `diff = curr - prev`（`diff <= 0` なら `6 + diff`）で計算します。
2. **Part 1**: スタート位置 `?r` を先頭に付けて隣接ペアの移動距離を合計します。
3. **Part 2**: 毎回もっとも遠い色を貪欲に選ぶと、同じ色を使い切ったあと 1 つ手前の色へ移る動きになるため、スタートの `r` から反時計回りの順（`r → v → b → g → y → o`）に並べ替えることと完全に同値になります。`?r` を `6` として降順ソートし、Part 1 の `solve/1` をそのまま再利用しました。

### 解答コード

```elixir
defmodule AdventOfCode2026Day2 do
  @waypoints %{?r => 0, ?o => 1, ?y => 2, ?g => 3, ?b => 4, ?v => 5}

  def color_to_num(color) do
    @waypoints
    |> Map.get(color)
  end
end
```

```elixir
defmodule AdventOfCode2026Day2Part1 do
  def run(input) do
    input
    |> parse_input()
    |> solve()
  end

  def solve(input) do
    [?r | input]
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.sum_by(fn [before_color, current_color] ->
      calculate(current_color, before_color)
    end)
  end

  defp parse_input(input) do
    input
    |> String.trim()
    |> String.to_charlist()
  end

  defp calculate(current_color, before_color) do
    diff =
      AdventOfCode2026Day2.color_to_num(current_color) -
        AdventOfCode2026Day2.color_to_num(before_color)

    do_calculate(diff)
  end

  defp do_calculate(v) when v <= 0, do: 6 + v
  defp do_calculate(v), do: v
end
```

```elixir
defmodule AdventOfCode2026Day2Part2 do
  def run(input) do
    input
    |> parse_input()
    |> solve()
  end

  defp parse_input(input) do
    input
    |> String.trim()
    |> String.to_charlist()
    |> Enum.sort_by(&color_to_num/1, :desc)
  end

  defp color_to_num(?r), do: 6
  defp color_to_num(color), do: AdventOfCode2026Day2.color_to_num(color)

  defp solve(sorted_charlist) do
    sorted_charlist
    |> AdventOfCode2026Day2Part1.solve()
  end
end
```

</details>

<details><summary>Antigravity 2.0 によるレビュー</summary>

自力で解いたあと、Antigravity 2.0 にコードレビューしてもらい、次の 3 点を取り入れました。

1. `parse_input/1` に `String.trim/1` を追加
   * ヒアドキュメントやコピペ入力の末尾に含まれる改行によるエラーを防ぎます。
2. `calculate/2` の `Kernel.-` パイプを素直な引き算に変更
   * パイプの途中で `Kernel.-` を呼ぶより、引き算をそのまま書いたほうが意図を読み取りやすくなります。
3. `solve/1` の `Enum.reduce/3` を `[?r | input] |> Enum.chunk_every(2, 1, :discard) |> Enum.sum_by/2` にリファクタ
   * 2 つずつ 1 つずらしで移動区間のペアを組み、最後の要素は到達済みなので `:discard` で捨てます。アキュムレータの状態タプル `{acc_cnt, before_color}` や `elem(0)` が消えて Elixir らしくすっきり書けます（`Enum.sum_by/2` は Elixir 1.18 以降）。

</details>

## さいごに

Day 2 も自力でスムーズに解けました。このまま [Advent of Code 2026](https://adventofcode.com/2026) を引き続き解いていくことを楽しみたいと思います。

[Advent of Code 2026](https://adventofcode.com/2026) を解くことは、闘魂活動だと思います。

**元氣ですかーッ！ 元氣があれば、なんでもできる。ありがとー！**

---

![アピオス（畑のうなぎ）](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/a20f8e73-ba77-4bcd-8e75-1717502aaefc.png)
