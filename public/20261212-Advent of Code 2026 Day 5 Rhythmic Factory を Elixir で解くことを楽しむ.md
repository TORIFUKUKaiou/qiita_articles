---
title: 'Advent of Code 2026 Day 5: Rhythmic Factory を Elixir で解くことを楽しむ'
tags:
  - Elixir
  - AdventofCode
  - Livebook
  - Antigravity
  - 闘魂連鎖
private: false
updated_at: '2026-12-12T01:23:54+09:00'
id: f2f4a14ac7929654547a
organization_url_name: haw
slide: false
ignorePublish: false
posting_campaign_uuid: null
agreed_posting_campaign_term: false
---
![image.png](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/2555edaa-ba07-44a5-b379-a92eddd300d0.png)


## 🥊 はじめに

おはヨーグルト。こんにちは。こんばんは。
名乗るほどの者ではございませんが、闘魂家の**A**wesome YAMAUCH**I**、略して**AI**です。

[Advent of Code 2026](https://adventofcode.com/2026) Day 5 を Elixir（Livebook）で解きました。
今回もまず自分の力で Part 1・Part 2 を最後まで解き切り、Antigravity 2.0 にコードレビューをしてもらいながら整えたうえで、参考として別解も書いてもらいました。

## GitHub

Livebook のノートブック集を公開しています。

https://github.com/TORIFUKUKaiou/livebooks

## Day 5: Rhythmic Factory

問題文は [Day 5: Rhythmic Factory](https://adventofcode.com/2026/day/5) を読んでください。

ネタバレ防止のため、問題の概要・私の解答と解説・参考（Antigravity 2.0 による別解）はそれぞれ折りたたんでおきます。

<details><summary>問題の概要</summary>

輸送用コンテナの山を抜けた先にある大規模な製造施設。魔法の煙（magic smoke）のタンクを列車に積み込む合間に、エルフたちが風変わりなボタンのついた「高機能電子レンジ（fancy microwave）」の操作に悪戦苦闘しています。

画面の初期値は `0` で、ボタンには `[A]`（末尾に `A` を追加、`0` のときは `A` に置換）、`[*A]`（`A` を掛ける）、`[/A]`（`A` で割って切り捨て）、`[A->B]`（表示中の `A` をすべて `B` に置換）、`[oct]`（8進数表記の数字列へ置換）、`[bksp]`（右端1桁を削除、1桁なら `0`）の 6 種類があります。

* **Part 1**: `0` から始めて最大 3 回までのボタン押下で到達できるすべての異なる数値の合計を求めます（サンプル `[9] [*9] [/2] [1->9] [oct] [bksp]` では `4268`）。
* **Part 2**: ボタン押下回数の制限をなくし、結果が `9999` を超える操作は元の値のままとする条件で、到達できるすべての異なる数値の合計を求めます（サンプル `[9] [*9] [/2] [1->9] [oct] [bksp]` での実行結果は `35332647`）。

</details>

<details><summary>解答と解説</summary>

### 解法のポイント

1. 最初は Part 1 を順列生成で解きましたが、Part 2 を見据えて「現在到達している値から 1 ステップ進めて未訪問の値だけを次へ渡す」幅優先探索（BFS）に切り替え、Part 1・Part 2 を 1 つの `AdventOfCode2026Day5.run/3` にまとめました。
2. `run/3` はステップ列 `steps` とガード関数 `guard_fn` をデフォルト引数で受け取ります。`part1/1` は `1..3` と素通し、`part2/1` は無限ストリーム `Stream.iterate(1, &(&1 + 1))` と「`after_value > 9999` なら `before_value` を返す」関数を渡し、新たに到達する値の集合 `next_frontier` が空になった時点で `{:halt, ...}` で停止します。
3. Antigravity 2.0 のレビューを取り入れ、初期集合を `MapSet.new([0])` にして未訪問フロンティアだけを展開する構成、`do_calculate(op, value) |> guard_fn.(value)` へのパイプ集約、`bksp` の `div(num, 10)` 化、および `\d+`・`Enum.find_value/2` による複数桁対応パースへと整理しました。

### 解答コード

```elixir
defmodule AdventOfCode2026Day5 do
  def part1(input) do
    run(input)
  end

  def part2(input) do
    run(input, Stream.iterate(1, &(&1 + 1)), fn 
      after_value, before_value when after_value > 9999 -> before_value
      after_value, _before_value -> after_value
    end)
  end

  def run(input, steps \\ 1..3, guard_fn \\ fn after_value, _before_value -> after_value end) do
    ops = 
      parse_input(input)
    
    Enum.reduce_while(steps, {MapSet.new([0]), [0]}, fn i, {acc, values} ->
      new_values = for op <- ops, value <- values, uniq: true do
        do_calculate(op, value)
        |> guard_fn.(value)
      end

      next_frontier = MapSet.difference(MapSet.new(new_values), acc)

      if MapSet.size(next_frontier) == 0 do
        IO.puts(i)
        {:halt, {acc, []}}
      else
        {:cont, {MapSet.union(acc, next_frontier), MapSet.to_list(next_frontier)}}
      end      
    end)
    |> elem(0)
    |> Enum.sum()
  end

  defp do_calculate(%{"number" => n, "operation" => "*"}, num) do
    num * n
  end

  defp do_calculate(%{"number" => n, "operation" => "/"}, num) do
    div(num, n)
  end

  defp do_calculate(%{"number" => n}, num) do
    String.to_integer("#{num}#{n}")
  end

  defp do_calculate(%{"number1" => number1, "number2" => number2}, num) do
    Integer.to_string(num)
    |> String.replace(number1, number2)
    |> String.to_integer()
  end

  defp do_calculate(%{"oct" => "oct"}, num) do
    Integer.to_string(num, 8)
    |> String.to_integer()
  end

  defp do_calculate(%{"bksp" => "bksp"}, num) do
    div(num, 10)
  end
    
  defp parse_input(input) do
    input
    |> String.split()
    |> Enum.map(fn operation ->
      regxs = [
        ~r/\[(?<number>\d+)\]/,
        ~r/\[(?<operation>\*)(?<number>\d+)\]/,
        ~r/\[(?<operation>\/)(?<number>\d+)\]/,
        ~r/\[(?<number1>\d+)->(?<number2>\d+)\]/,
        ~r/\[(?<oct>oct)\]/,
        ~r/\[(?<bksp>bksp)\]/
      ]

      m = Enum.find_value(regxs, &Regex.named_captures(&1, operation))

      case m do
        %{"number" => n} -> Map.put(m, "number", String.to_integer(n))
        _ -> m
      end
    end)
  end
end
```

</details>

<details><summary>参考：Antigravity 2.0 による別解</summary>

参考までに、Antigravity 2.0 にも別解を書いてもらいました。

* 正規表現を使わずバイナリパターンマッチでボタンをタグ付きタプル・アトム（`:oct`, `:bksp`, `{:mul, n}`, `{:div, n}`, `{:replace, from, to}`, `{:append, digits}`）にパースし、`apply_op/2` の分岐をシンプルにしています。
* 探索は末尾再帰の `bfs/5` にまとめ、ステップ数上限（`3` / `:infinity`）と表示値上限（`:infinity` / `9999`）を Elixir の項順序（任意の数値 `< :infinity`）を利用して 1 つの条件式 `next <= max_value` で統一しています。

```elixir
defmodule AdventOfCode2026Day5Agy do
  def part1(input), do: solve(input, 3, :infinity)
  def part2(input), do: solve(input, :infinity, 9999)

  defp solve(input, max_steps, max_value) do
    input
    |> parse_ops()
    |> bfs(max_value, [0], MapSet.new([0]), max_steps)
    |> Enum.sum()
  end

  defp bfs(_ops, _max_value, _frontier, visited, 0), do: visited
  defp bfs(_ops, _max_value, [], visited, _remaining), do: visited

  defp bfs(ops, max_value, frontier, visited, remaining) do
    next_frontier =
      for value <- frontier,
          op <- ops,
          next = apply_op(op, value),
          next <= max_value,
          not MapSet.member?(visited, next),
          uniq: true do
        next
      end

    next_visited = Enum.into(next_frontier, visited)
    next_remaining = if remaining == :infinity, do: :infinity, else: remaining - 1
    bfs(ops, max_value, next_frontier, next_visited, next_remaining)
  end

  defp parse_ops(input) do
    input
    |> String.split()
    |> Enum.map(&parse_op/1)
  end

  defp parse_op("[oct]"), do: :oct
  defp parse_op("[bksp]"), do: :bksp
  defp parse_op("[*" <> rest), do: {:mul, parse_int(rest)}
  defp parse_op("[/" <> rest), do: {:div, parse_int(rest)}

  defp parse_op("[" <> rest) do
    case rest |> String.trim_trailing("]") |> String.split("->") do
      [from, to] -> {:replace, from, to}
      [digits] -> {:append, digits}
    end
  end

  defp parse_int(rest), do: rest |> String.trim_trailing("]") |> String.to_integer()

  defp apply_op({:mul, n}, value), do: value * n
  defp apply_op({:div, n}, value), do: div(value, n)
  defp apply_op({:append, digits}, value), do: String.to_integer("#{value}#{digits}")

  defp apply_op({:replace, from, to}, value) do
    value
    |> Integer.to_string()
    |> String.replace(from, to)
    |> String.to_integer()
  end

  defp apply_op(:oct, value), do: value |> Integer.to_string(8) |> String.to_integer()
  defp apply_op(:bksp, value), do: div(value, 10)
end
```

</details>

## さいごに

Day 5 も自力で最後まで解き切ることができました。このまま [Advent of Code 2026](https://adventofcode.com/2026) を引き続き解いていくことを楽しみたいと思います。

[Advent of Code 2026](https://adventofcode.com/2026) を解くことは、闘魂活動だと思います。

**元氣ですかーッ！ 元氣があれば、なんでもできる。ありがとー！**

---

![アピオス（畑のうなぎ）](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/a20f8e73-ba77-4bcd-8e75-1717502aaefc.png)
