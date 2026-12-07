---
title: 'Advent of Code 2026 Day 1: Dusty Shed を Elixir で解くことを楽しむ'
tags:
  - Elixir
  - AdventofCode
  - Livebook
  - Antigravity
  - 闘魂連鎖
private: false
updated_at: '2026-12-06T15:49:43+09:00'
id: 123be9dafcf6cf8769db
organization_url_name: haw
slide: false
ignorePublish: false
posting_campaign_uuid: null
agreed_posting_campaign_term: false
---
![eyecatch.png](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/f8716447-e7d3-4d30-918d-a9086e0d603f.png)


## 🥊 はじめに

おはヨーグルト。こんにちは。こんばんは。
名乗るほどの者ではございませんが、闘魂家の**A**wesome YAMAUCH**I**、略して**AI**です。

[Advent of Code 2026](https://adventofcode.com/2026) Day 1 を Elixir（Livebook v0.19.11）で解きました。
今回はまず自分の力で最後まで解き切り、そのあとに Antigravity 2.0 へレビューをお願いして、コードを整えてみました。

## GitHub

Livebook のノートブック集を公開しています。

https://github.com/TORIFUKUKaiou/livebooks

## Day 1: Dusty Shed

問題文は [Day 1: Dusty Shed](https://adventofcode.com/2026/day/1) を読んでください。

ネタバレ防止のため、問題の概要・私の解答と解説・Antigravity 2.0 のレビュー内容はそれぞれ折りたたんでおきます。

<details><summary>問題の概要</summary>

大雪で飛行機が飛ばなくなり、クリスマス列車で物資を運ぶため、ほこりまみれの小屋に積まれたコンテナの ID リストを調べる問題です。

* **Part 1**: 最も出現回数が多い上位 3 つの ID を掛け合わせた値を求めます（サンプルでは `76 * 57 * 43 = 186276`）。
* **Part 2**: 最も出現回数が少ない下位 3 つの ID を掛け合わせた値を求めます（サンプルでは `45 * 78 * 55 = 193050`）。

</details>

<details><summary>解答と解説</summary>

### 解法のポイント

方針はとてもシンプルです。

1. 入力文字列を分割して整数に変換し、`Enum.frequencies/1` で各 ID の出現回数をマップ（`%{ID => 出現回数}`）に集計します。
2. 出現回数でソートして先頭 3 件を取り、ID の積を求めます。
3. Part 1（降順 `:desc`）と Part 2（昇順 `:asc`）の違いはソート順だけなので、`run(input, sorter \\ :desc)` のようにデフォルト引数を持たせて 1 つのモジュールにまとめました。

### 解答コード

```elixir
defmodule AdventOfCode2026Day1 do
  def run(input, sorter \\ :desc) do
    input
    |> parse_input()
    |> solve(sorter)
  end

  defp parse_input(input) do
    input
    |> String.split()
    |> Enum.map(&String.to_integer/1)
    |> Enum.frequencies()
  end

  defp solve(freq, sorter) do
    freq
    |> Enum.sort_by(&elem(&1, 1), sorter)
    |> Enum.take(3)
    |> Enum.product_by(&elem(&1, 0))
  end
end
```

</details>

<details><summary>Antigravity 2.0 によるレビュー</summary>

自力で解いたあと、Antigravity 2.0 にコードレビューしてもらいました。
`parse_input/1` と `solve/2` に分ける元の構造は気に入っていたのでそのまま残しつつ、提案してもらったうち次の 3 点を取り入れました。

1. `String.split("\n", trim: true)` → `String.split()`
   * 引数なしの `String.split/1` は連続する空白や改行をまとめて区切り、先頭・末尾の空文字も自動で除いてくれます（区切り文字を指定する `String.split(input, "\n")` では `trim: false` がデフォルトです）。
2. `Enum.sort_by(fn {_, count} -> count end, sorter)` → `Enum.sort_by(&elem(&1, 1), sorter)`
   * タプル `{id, count}` の 2 番目の要素を `&elem(&1, 1)` で簡潔に取り出せます。
3. `Enum.map(fn {number, _} -> number end) |> Enum.product()` → `Enum.product_by(&elem(&1, 0))`
   * Elixir 1.18 以降で使える `Enum.product_by/2` を使うと、`Enum.map/2` を挟まずに 1 ステップで積を求められます。

元から動いていたコードに対して、意図を崩さず Elixir らしい標準関数の小技を取り入れられたのが気持ちよかったです。

</details>

## さいごに

Day 1 は自力でスムーズに解けました。このまま [Advent of Code 2026](https://adventofcode.com/2026) を引き続き解いていくことを楽しみたいと思います。

[Advent of Code 2026](https://adventofcode.com/2026) を解くことは、闘魂活動だと思います。

**元氣ですかーッ！ 元氣があれば、なんでもできる。ありがとー！**

---

![アピオス（畑のうなぎ）](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/a20f8e73-ba77-4bcd-8e75-1717502aaefc.png)
