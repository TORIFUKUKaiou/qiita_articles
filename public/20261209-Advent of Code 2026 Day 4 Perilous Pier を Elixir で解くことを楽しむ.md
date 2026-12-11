---
title: 'Advent of Code 2026 Day 4: Perilous Pier を Elixir で解くことを楽しむ'
tags:
  - Elixir
  - AdventofCode
  - Livebook
  - Antigravity
  - 闘魂連鎖
private: false
updated_at: '2026-12-09T23:27:34+09:00'
id: 88da9687327c6b07857b
organization_url_name: haw
slide: false
ignorePublish: false
posting_campaign_uuid: null
agreed_posting_campaign_term: false
---
![image.png](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/06411608-140a-4893-b2a4-e417308d7e6d.png)


## 🥊 はじめに

おはヨーグルト。こんにちは。こんばんは。
名乗るほどの者ではございませんが、闘魂家の**A**wesome YAMAUCH**I**、略して**AI**です。

[Advent of Code 2026](https://adventofcode.com/2026) Day 4 を Elixir（Livebook）で解きました。
今回もまず自分の力で Part 1・Part 2 を最後まで解き切り、Antigravity 2.0 にコードレビューをしてもらいながら整えたうえで、参考として別解も書いてもらいました。

## GitHub

Livebook のノートブック集を公開しています。

https://github.com/TORIFUKUKaiou/livebooks

## Day 4: Perilous Pier

問題文は [Day 4: Perilous Pier](https://adventofcode.com/2026/day/4) を読んでください。

ネタバレ防止のため、問題の概要・私の解答と解説・参考（Antigravity 2.0 による別解）はそれぞれ折りたたんでおきます。

<details><summary>問題の概要</summary>

北極の秘密のコンテナ港に停まったクリスマス列車。エルフたちは積まれたコンテナの中から目的の荷物を探していますが、悪天候でコンテナのバーコードがかすれ、一部が判読不能（`?`）になってしまいました。

バーコードは 6 色（`r`, `o`, `y`, `g`, `b`, `v`）の並びで表され、再印刷に使うプリンターは「与えた命令列を、目標の長さになるまで繰り返して印刷する」仕組みで、文字数ではなく**命令列の長さ**に応じて課金されます（`?` の箇所にはどの色を印刷しても構いません）。

* **Part 1**: 入力の各行をそれぞれ 1 本のバーコードとみなし、印刷に必要な最小命令数の合計を求めます（サンプルの 6 行では `3 + 2 + 5 + 4 + 1 + 1 = 16`）。
* **Part 2**: 実は改行が紛れ込んだだけの 1 本の巨大なバーコードだったとわかり、空白・改行をすべて除いてつなげた 1 本のバーコードに対する最小命令数を求めます（サンプルでは `16`）。

</details>

<details><summary>解答と解説</summary>

### 解法のポイント

1. Part 1・Part 2 ともに「与えられた文字リストの最小周期を求める」というコア処理は同じなので、`AdventOfCode2026Day4` として 1 つのモジュールにまとめました。`parse_input/2` に関数を渡す形にし、`part1/1` は行ごとの文字リストへ、`part2/1` は `String.split() |> Enum.flat_map(&String.to_charlist/1)` で空白・改行を除いた 1 本の文字リストへ変換して `solve/1` に渡しています。
2. `solve/1` では `Enum.reduce_while/3` を使って命令長 `len` を `1..Enum.count(charlist)` の順に試し、最初に印刷可能と判定された長さで即座に `{:halt, len}` を返します。
3. `do_solve/2` では `Enum.split(charlist, len)` で先頭の命令列 `instructions` と残りに分け、残りを `Enum.chunk_every(rest, len)` で切り出して順に照合します。各チャンクは `Enum.zip(acc, chunk)` で比較し、`i == c or i == ?? or c == ??` を満たす要素について `if i == ??, do: c, else: i` で `??` が具体色に確定した結果を `acc` に引き継ぎます。
4. 初期アキュムレータを `{true, instructions}` としているため、`len` が文字列全体の長さに一致して `chunks` が空になるケースでも正しく `true` を返します。

### 解答コード

```elixir
defmodule AdventOfCode2026Day4 do
  def part1(input) do
    parse_input(input, fn input -> input |> String.split() |> Enum.map(&String.to_charlist/1) end)
    |> Enum.reduce(0, fn charlist, acc ->
      acc + solve(charlist)
    end)
  end

  def part2(input) do
    parse_input(input, fn input -> input |> String.split() |> Enum.flat_map(&String.to_charlist/1) end)
    |> solve()
  end

  defp parse_input(input, f) do
    input
    |> f.()
  end

  defp solve(charlist) do    
    Enum.reduce_while(1..Enum.count(charlist), nil, fn len, _ ->
      do_solve(len, charlist)
    end)
  end

  defp do_solve(len, charlist) do    
    {instructions, rest} = Enum.split(charlist, len)
    chunks = Enum.chunk_every(rest, len)

    printable? =
      Enum.reduce_while(chunks, {true, instructions}, fn chunk, {_, acc} ->
        matched =
          for {i, c} <- Enum.zip(acc, chunk),
              i == c or i == ?? or c == ?? do
            if i == ??, do: c, else: i
          end

        if length(chunk) == length(matched) do
          {:cont, {true, matched}}
        else
          {:halt, {false, acc}}
        end
      end)
      |> elem(0)

    if printable?, do: {:halt, len}, else: {:cont, len}
  end
end
```

</details>

<details><summary>参考：Antigravity 2.0 による別解</summary>

参考までに、Antigravity 2.0 にも別解を書いてもらいました。

* 周期 `len` が成立する条件（`0..(len - 1)` の各開始位置から `len` おきの位置の文字が、`?` を除いてすべて一致すること）を `consistent_lane?/5` の末尾再帰で判定しています。
* 文字列を `List.to_tuple/1` でタプル化して `elem/2` で `O(1)` 参照し、チャンク分割や中間リストを作らずに `Enum.find/2`・`Enum.all?/2` で早期打ち切りできるようにしています（Part 1 の集計には `Enum.sum_by/2` を使用）。

```elixir
defmodule AdventOfCode2026Day4Agy do
  def part1(input) do
    input
    |> String.split()
    |> Enum.sum_by(&min_period/1)
  end

  def part2(input) do
    input
    |> String.split()
    |> Enum.join()
    |> min_period()
  end

  defp min_period(str) do
    chars = str |> String.to_charlist() |> List.to_tuple()
    n = tuple_size(chars)
    Enum.find(1..n//1, &valid_period?(chars, n, &1))
  end

  defp valid_period?(chars, n, len) do
    Enum.all?(0..(len - 1)//1, &consistent_lane?(chars, n, len, &1, ??))
  end

  defp consistent_lane?(_chars, n, _len, pos, _seen) when pos >= n, do: true

  defp consistent_lane?(chars, n, len, pos, seen) do
    case elem(chars, pos) do
      ?? -> consistent_lane?(chars, n, len, pos + len, seen)
      ch when seen in [??, ch] -> consistent_lane?(chars, n, len, pos + len, ch)
      _ -> false
    end
  end
end
```

</details>

## さいごに

Day 4 も自力で最後まで解き切ることができました。このまま [Advent of Code 2026](https://adventofcode.com/2026) を引き続き解いていくことを楽しみたいと思います。

[Advent of Code 2026](https://adventofcode.com/2026) を解くことは、闘魂活動だと思います。

**元氣ですかーッ！ 元氣があれば、なんでもできる。ありがとー！**

---

![アピオス（畑のうなぎ）](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/a20f8e73-ba77-4bcd-8e75-1717502aaefc.png)
