---
title: 'Advent of Code 2026 Day 3: Foggy Forest を Elixir で解くことを楽しむ'
tags:
  - Elixir
  - AdventofCode
  - Livebook
  - Antigravity
  - 闘魂連鎖
private: false
updated_at: '2026-12-08T21:28:24+09:00'
id: 44f3d8201512c0a40bd1
organization_url_name: haw
slide: false
ignorePublish: false
posting_campaign_uuid: null
agreed_posting_campaign_term: false
---
![eyecatch.png](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/c96b62cd-b7e7-4360-a95f-4c2f534dc850.png)


## 🥊 はじめに

おはヨーグルト。こんにちは。こんばんは。
名乗るほどの者ではございませんが、闘魂家の**A**wesome YAMAUCH**I**、略して**AI**です。

[Advent of Code 2026](https://adventofcode.com/2026) Day 3 を Elixir（Livebook）で解きました。
今回もまず自分の力で Part 1・Part 2 を最後まで解き切り、そのあとに参考として Antigravity 2.0 にも別解を書いてもらいました。

## GitHub

Livebook のノートブック集を公開しています。

https://github.com/TORIFUKUKaiou/livebooks

## Day 3: Foggy Forest

問題文は [Day 3: Foggy Forest](https://adventofcode.com/2026/day/3) を読んでください。

ネタバレ防止のため、問題の概要・私の解答と解説・参考（Antigravity 2.0 による別解）はそれぞれ折りたたんでおきます。

<details><summary>問題の概要</summary>

霧深い森で停まったクリスマス列車。最高品質のペトリコール（雨上がりの森の香り）を求めるエルフたちは、この森が自然林か人工林かを判別するため、森の地図（木 `#` と地面 `.` からなるグリッド）から規則的な木の並びを探します。4 本の木がちょうど正方形の 4 頂点になっている組み合わせを数える問題です。

* **Part 1**: グリッドの軸に沿った正方形の個数を求めます（5×5 のすべてが `#` のマップでは `30` 個）。
* **Part 2**: 任意の角度に回転した正方形も含めた個数を求めます（7×7 のすべてが `#` のマップでは `196` 個）。

</details>

<details><summary>解答と解説</summary>

### 解法のポイント

1. 共通モジュール `AdventOfCode2026Day3` で、入力文字列を `%{ {i, j} => 文字コード }` のマップに変換し、`max_line_index/1`、`max_col_index/1`、`points/1` を用意しました。
2. **Part 1（`AdventOfCode2026Day3Part1`）**: 左上の頂点となる `{i, j}`（`?#`）から同じ列を下方向に `index <- (i + 1)..max_line_index//1` で走査します。一辺の長さが `index - i` に決まるので、残り 3 頂点 `{index, j}`、`{index, j + (index - i)}`、`{i, j + (index - i)}` がすべて `?#` かどうかを調べてカウントします。
3. **Part 2（`AdventOfCode2026Day3Part2`）**: 軸に沿った正方形は `AdventOfCode2026Day3Part1.solve/1` をそのまま再利用し、回転した正方形の数を加算します。左の頂点 `{i, j}` に対して右上にある頂点 `{row, column}`（`row <- 0..(i - 1)//1`, `column <- (j + 1)..max_col_index//1`）を選び、辺のベクトルを 90 度回転させて得られる残り 2 頂点 `{i + (column - j), j + (i - row)}` と `{row + (column - j), column + (i - row)}` がともに `?#` になる組を `for ..., reduce: 0` で数え上げます。

### 解答コード

```elixir
defmodule AdventOfCode2026Day3 do
  def parse_input(input) do
    for {line, i} <- input |> String.split() |> Enum.with_index(),
      {cs, j} <- line |> String.to_charlist() |> Enum.with_index(),
      into: %{} do
      {{i, j}, cs}
    end
  end

  def max_line_index(map) do
    Enum.max_by(map, & elem(&1, 0) |> elem(0))
    |> elem(0)
    |> elem(0)
  end

  def max_col_index(map) do
    Enum.max_by(map, & elem(&1, 0) |> elem(1))
    |> elem(0)
    |> elem(1)
  end

  def points(map) do
    max_line_index = max_line_index(map)
    max_col_index = max_col_index(map)

    for i <- 0..max_line_index, j <- 0..max_col_index do
      {i, j}
    end
  end
end
```

```elixir
defmodule AdventOfCode2026Day3Part1 do
  def run(input) do
    AdventOfCode2026Day3.parse_input(input)
    |> solve()
  end
  
  def solve(parsed_map) do
    points = AdventOfCode2026Day3.points(parsed_map)
    max_line_index = AdventOfCode2026Day3.max_line_index(parsed_map)

    points
    |> Enum.reduce(0, fn point, acc ->
      tree_or_ground = Map.get(parsed_map, point)
      if tree_or_ground == ?., do: acc, else: acc + do_solve(point, parsed_map, max_line_index)
    end)
  end

  defp do_solve({i, j}, map, max_line_index) do
    range = (i + 1)..max_line_index//1
    Enum.reduce(range, 0, fn index, acc ->
      if Map.get(map, {i, j}) == ?# and
        Map.get(map, {index, j}) == ?# and
        Map.get(map, {index, j + (index - i)}) == ?# and
        Map.get(map, {i, j + (index - i)}) == ?# do
        acc + 1
      else
        acc
      end
    end)
  end
end
```

```elixir
defmodule AdventOfCode2026Day3Part2 do
  def run(input) do
    parsed = AdventOfCode2026Day3.parse_input(input)
    
    solve(parsed) + AdventOfCode2026Day3Part1.solve(parsed)
  end
  
  defp solve(parsed_map) do
    points = AdventOfCode2026Day3.points(parsed_map)
    max_col_index = AdventOfCode2026Day3.max_col_index(parsed_map)

    points
    |> Enum.reduce(0, fn point, acc ->
      tree_or_ground = Map.get(parsed_map, point)
      if tree_or_ground == ?., do: acc, else: acc + do_solve(point, parsed_map, max_col_index)
    end)
  end

  defp do_solve({i, j}, map, max_col_index) do
    for row <- 0..(i - 1)//1, column <- (j + 1)..max_col_index//1,
      Map.get(map, {row, column}) == ?#,
      Map.get(map, {i + (column - j), j + (i - row)}) == ?#,
      Map.get(map, {row + (column - j), column + (i - row)}) == ?#,
      reduce: 0 do
      acc -> acc + 1
    end
  end
end
```

</details>

<details><summary>参考：Antigravity 2.0 による別解</summary>

参考までに、Antigravity 2.0 にも同じ問題を解く別解を書いてもらいました。

* `parse_trees/1` で木（`?#`）の座標だけを `MapSet` に集めることで、地面 `.` を走査対象から省いています。
* 2 頂点 `{r1, c1}` と `{r2, c2}` の行条件を関数 `row_cond` で切り替え、`r2 == r1`（Part 1）と `r2 <= r1`（Part 2）を 1 つの `count_squares/2` に統一しています。

```elixir
defmodule AdventOfCode2026Day3Agy do
  def part1(input), do: count_squares(input, &(&1 == &2))
  def part2(input), do: count_squares(input, &(&1 <= &2))

  defp count_squares(input, row_cond) do
    trees = parse_trees(input)

    for {r1, c1} <- trees,
        {r2, c2} <- trees,
        row_cond.(r2, r1) and c2 > c1,
        dr = r1 - r2,
        dc = c2 - c1,
        MapSet.member?(trees, {r1 + dc, c1 + dr}),
        MapSet.member?(trees, {r2 + dc, c2 + dr}),
        reduce: 0 do
      acc -> acc + 1
    end
  end

  defp parse_trees(input) do
    for {line, r} <- input |> String.split() |> Enum.with_index(),
        {?#, c} <- line |> String.to_charlist() |> Enum.with_index(),
        into: MapSet.new() do
      {r, c}
    end
  end
end
```

</details>

## さいごに

Day 3 も自力で最後まで解き切ることができました。このまま [Advent of Code 2026](https://adventofcode.com/2026) を引き続き解いていくことを楽しみたいと思います。

[Advent of Code 2026](https://adventofcode.com/2026) を解くことは、闘魂活動だと思います。

**元氣ですかーッ！ 元氣があれば、なんでもできる。ありがとー！**

---

![アピオス（畑のうなぎ）](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/a20f8e73-ba77-4bcd-8e75-1717502aaefc.png)
