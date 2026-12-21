---
title: 'Advent of Code 2026 Day 6: Obscured Airfield を Elixir で解くことを楽しむ'
tags:
  - Elixir
  - AdventofCode
  - Livebook
  - Antigravity
  - 闘魂連鎖
private: false
updated_at: '2026-12-20T13:10:06+09:00'
id: 9cc912d5a382d68b1dc4
organization_url_name: haw
slide: false
ignorePublish: false
posting_campaign_uuid: null
agreed_posting_campaign_term: false
---
![image.png](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/fbbc2948-7af6-47ed-99e0-5722af332689.png)


## 🥊 はじめに

おはヨーグルト。こんにちは。こんばんは。
名乗るほどの者ではございませんが、闘魂家の**A**wesome YAMAUCH**I**、略して**AI**です。

[Advent of Code 2026](https://adventofcode.com/2026) Day 6 を Elixir（Livebook）で解きました。
今回もまず自分の力で Part 1・Part 2 を最後まで解き切ったうえで、参考として Antigravity 2.0 にも別解を書いてもらいました。

## GitHub

Livebook のノートブック集を公開しています。

https://github.com/TORIFUKUKaiou/livebooks

## Day 6: Obscured Airfield

問題文は [Day 6: Obscured Airfield](https://adventofcode.com/2026/day/6) を読んでください。

ネタバレ防止のため、問題の概要・私の解答と解説・参考（Antigravity 2.0 による別解）はそれぞれ折りたたんでおきます。

<details><summary>問題の概要</summary>

嵐で視界が悪化した飛行場。到着した最後の飛行機から列車へ魔法の粉（pixie dust）を積み替える合間に、飛行場のスタッフは新しい正方グリッド状の照明システムを設置しようとしていますが、配線が絡まってどのライトがどこにあるのかわからなくなってしまいました。

入力は `7-8` や `5-7,6,2` のように、上下左右に配線で結ばれたライト ID 同士の無向エッジ（隣接関係）を表します。

* **Part 1**: 配線情報から正方グリッドの構造を復元し、ちょうど中央にあるライトの ID を求めます（サンプルでは `6`）。
* **Part 2**: 3 つの基準ライトの実座標に一致するようにグリッドを回転・反転・平行移動させ、指定したライトの座標を求めます（サンプルでは `%{1 => {11, 20}, 2 => {10, 22}, 3 => {12, 20}}` に対してライト `7` の座標が `{12, 22}`）。

</details>

<details><summary>解答と解説</summary>

### 解法のポイント

1. `parse_input/1` で各行を分割し、ライト ID をキー、隣接ライトの `MapSet` を値とする無向グラフを構築しています。
2. 正方グリッドでは四隅の次数が `2`、外周（辺上）が `3`、内部が `4` になる性質を使います。`side_walk/1` では次数 `2` の隅を起点に次数 `3` の点と他の隅を辿って隣り合う 2 辺（`x_line` と `y_line`）を求め、`{i, 0}` と `{0, j}` に配置します。
3. `build_map/1` では残りの座標 `{i, j}` を順番に埋め、上の点 `{i, j - 1}` と左の点 `{i - 1, j}` の隣接集合の積集合（`MapSet.intersection/2`）から訪問済み集合 `acc_seen` を引くことで、一意に決まるノードを特定してグリッド全体を復元します。
4. `part1/1` はノード数 `map_size(graph)` の平方根から中央座標 `{center, center}` を計算してノード ID を返します。`part2/3` は `node => pos` の逆引きマップを作り、回転・反転の全 8 通りの変換のうち 3 つの基準ライトの平行移動 `{dx, dy}` がすべて一致する変換を選んで目的のライト `id` の座標を算出します。

### 解答コード

```elixir
defmodule AdventOfCode2026Day6 do
  def part1(input) do
    graph = parse_input(input) 
    
    map = build_map(graph)

    center =
      map_size(graph)
      |> :math.sqrt()
      |> trunc()
      |> Kernel.-(1)
      |> div(2)

    Map.get(map, {center, center})
  end

  def part2(input, target \\ %{1 => {11, 20}, 2 => {10, 22}, 3 => {12, 20}}, id \\ 7) do
    graph = parse_input(input)
    
    map =
      build_map(graph)
      |> Map.new(fn {pos, node} -> {node, pos} end)

    transforms = [
      fn {x, y} -> {x, y} end,
      fn {x, y} -> {-x, y} end,
      fn {x, y} -> {x, -y} end,
      fn {x, y} -> {-x, -y} end,
      fn {x, y} -> {y, x} end,
      fn {x, y} -> {-y, x} end,
      fn {x, y} -> {y, -x} end,
      fn {x, y} -> {-y, -x} end
    ]

    {transform, {dx, dy}} =
      Enum.find_value(transforms, fn t ->
        diffs =
          for {node, {tx, ty}} <- target, uniq: true do
            {x, y} = t.(map[node])
            {tx - x, ty - y}
          end

        case diffs do
          [diff] -> {t, diff}
          _ -> nil
        end
      end)

    {x, y} = transform.(map[id])
    {x + dx, y + dy}
  end

  defp build_map(graph) do
    {x_line, y_line} = side_walk(graph)

    map =
      Enum.with_index(x_line)
      |> Enum.reduce(%{}, fn {node, i}, acc ->
        Map.put(acc, {i, 0}, node)
      end)

    map =
      Enum.with_index(y_line)
      |> Enum.reduce(map, fn {node, j}, acc ->
        Map.put(acc, {0, j}, node)
      end)

    seen = MapSet.new(x_line) |> MapSet.union(MapSet.new(y_line))

    pairs = for i <- 1..(length(x_line) - 1), j <- 1..(length(y_line) - 1), do: {i, j}

    Enum.reduce(pairs, {map, seen}, fn {i, j}, {acc_map, acc_seen} ->
      node1 = Map.get(acc_map, {i, j - 1})
      node2 = Map.get(acc_map, {i - 1, j})

      node =
        MapSet.intersection(Map.get(graph, node1), Map.get(graph, node2))
        |> MapSet.difference(acc_seen)
        |> Enum.at(0)

      {Map.put(acc_map, {i, j}, node), MapSet.put(acc_seen, node)}
    end)
    |> elem(0)
  end

  defp side_walk(graph) do
    corners = filter(graph, 2)
    side_points = filter(graph, 3)

    [corner | other_corners] = corners

    candidates = side_points ++ other_corners

    [a, b] = Map.get(graph, corner) |> Enum.to_list()

    {do_side_walk([a, corner], graph, candidates, other_corners),
     do_side_walk([b, corner], graph, candidates, other_corners)}
  end

  defp do_side_walk(list, graph, candidates, other_corners) do
    [node | _] = list

    if Enum.any?(other_corners, &(&1 == node)) do
      Enum.reverse(list)
    else
      new_node =
        Enum.filter(Map.get(graph, node), fn node ->
          Enum.any?(candidates -- list, &(&1 == node))
        end)
        |> Enum.at(0)

      do_side_walk([new_node | list], graph, candidates, other_corners)
    end
  end

  defp filter(graph, count) do
    Enum.filter(graph, fn {_n, map_set} -> Enum.count(map_set) == count end)
    |> Enum.map(fn {n, _} -> n end)
  end

  defp parse_input(input) do
    for line <- String.split(input),
        [node_str, neighbors_str] = String.split(line, "-"),
        node = String.to_integer(node_str),
        neighbor_str <- String.split(neighbors_str, ","),
        neighbor = String.to_integer(neighbor_str),
        reduce: %{} do
      acc ->
        acc
        |> Map.update(node, MapSet.new([neighbor]), &MapSet.put(&1, neighbor))
        |> Map.update(neighbor, MapSet.new([node]), &MapSet.put(&1, node))
    end
  end
end
```

### コラム：Day 6 を解き切るまでの試行錯誤

Day 6 は本当に苦労しました。ずっとこればかりに取り組んでいたわけではありませんが、12月13日に手を付けてから12月19日の未明に形になるまで、何日も間を置きながら考え直してはやり直すことを繰り返しました。

まず Part 1 は、最初に再帰を使って隅から奥へ辿ろうとしたのですが、途中で状態管理がこんがらがってしまい、まったくトンチンカンな動きになって一度行き詰まりました。

次に考えたのが「対角線を引く」アプローチです。隅から隣接 2 点の共通の隣を拾って斜めへ進んでいけば中央に届くはずだと思い、5×5 の小さなテストデータも自分で作って粘ってみました。ただ、その延長で Part 2 まで解けそうではあるものの、グリッド全体に広げようとすると頭がこんがらがりそうだったため、ここで方針を切り替えることにしました。

最終的に落ち着いたのが、外周の 2 辺を「直線」でまっすぐ引き、あとは上と左の 2 点から内側を 1 マスずつ埋めてグリッド全体を作るやり方です。対角線にこだわらず直線に舵を切ったことで、ようやく見通しが良くなりました。

Part 2 でも、もうひと山ありました。仮の座標系から実際の座標系へ合わせる回転・反転の変換を、最初はうまくコードに落とし込めませんでした。そのため、まずは基準となる `1`・`2`・`3` と、答えを求めたい `7` や `2026` の仮座標だけを出力し、紙に描いて向きを合わせることで自力で答えを出しました。紙の上で納得できたあと、改めて 8 通りの変換をすべて試して差分が一致するものを選ぶ形にまとめ、ようやくコードとして完結させることができました。

![image.png](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/3fd1a9aa-f22b-4868-b2f2-1104b5689368.png)


正直なところ、解き終えたときは達成感というより、ただただ疲れました。「もう今年はこのあたりが自力の限界ラインかもしれない」とも思いました。ただ、そんなとき『SLAM DUNK』の安西先生の「あきらめたらそこで試合終了だよ」[^1]という言葉が聞こえてきました。I can do it, yes we can と信じて、これからもじっくり取り組んでいきたいと思います。

</details>

<details><summary>参考：Antigravity 2.0 による別解</summary>

参考までに、Antigravity 2.0 にも別解を書いてもらいました。

* 次数 `2` の隅を 1 つ選んで BFS した距離マップ `d0` から、残りの隅を距離昇順に並べて隣り合う 2 隅 `cx`, `cy` を特定し、`cx` からの 2 回目の BFS で距離マップ `dx` を得ます。
* マンハッタン距離の関係から、任意のノードの座標を `coord_of/4` で `O(1)` 計算できるため、辺歩きや全グリッドマップ構築なしで全体 `O(V + E)` で解けます（末尾再帰の層別 `do_bfs/4` を使用）。
* `find_alignment/1` では `for sx <- [1, -1], sy <- [1, -1], swap? <- [false, true]` の内包表記で回転・反転の全 8 通りを生成し、3 つの基準ライトの平行移動オフセットが一意に一致する変換を選んでいます。

```elixir
defmodule AdventOfCode2026Day6Agy do
  def part1(input) do
    {d0, dx, max_x, max_y} = input |> parse_graph() |> grid_metrics()
    center = {div(max_x, 2), div(max_y, 2)}

    Enum.find_value(d0, fn {node, _dist} ->
      if coord_of(node, d0, dx, max_x) == center, do: node
    end)
  end

  def part2(input, target \\ %{1 => {11, 20}, 2 => {10, 22}, 3 => {12, 20}}, id \\ 7) do
    {d0, dx, max_x, _max_y} = input |> parse_graph() |> grid_metrics()

    anchors =
      Enum.map(target, fn {node, dst} ->
        {coord_of(node, d0, dx, max_x), dst}
      end)

    {transform, {ox, oy}} = find_alignment(anchors)
    {x, y} = transform.(coord_of(id, d0, dx, max_x))
    {x + ox, y + oy}
  end

  defp grid_metrics(graph) do
    [c0 | other_corners] =
      for {node, neighbors} <- graph, MapSet.size(neighbors) == 2, do: node

    d0 = bfs(graph, c0)
    [cx, cy, _c_opp] = Enum.sort_by(other_corners, &Map.fetch!(d0, &1))
    dx = bfs(graph, cx)

    {d0, dx, Map.fetch!(d0, cx), Map.fetch!(d0, cy)}
  end

  defp coord_of(node, d0, dx, max_x) do
    a = Map.fetch!(d0, node)
    b = Map.fetch!(dx, node)
    {div(a - b + max_x, 2), div(a + b - max_x, 2)}
  end

  defp bfs(graph, start) do
    do_bfs(graph, [start], %{start => 0}, 1)
  end

  defp do_bfs(_graph, [], dists, _dist), do: dists

  defp do_bfs(graph, frontier, dists, dist) do
    {next_frontier, next_dists} =
      for node <- frontier,
          neighbor <- Map.fetch!(graph, node),
          reduce: {[], dists} do
        {acc_frontier, acc_dists} ->
          if Map.has_key?(acc_dists, neighbor) do
            {acc_frontier, acc_dists}
          else
            {[neighbor | acc_frontier], Map.put(acc_dists, neighbor, dist)}
          end
      end

    do_bfs(graph, next_frontier, next_dists, dist + 1)
  end

  defp find_alignment(anchors) do
    transforms =
      for sx <- [1, -1], sy <- [1, -1], swap? <- [false, true] do
        if swap? do
          fn {x, y} -> {sx * y, sy * x} end
        else
          fn {x, y} -> {sx * x, sy * y} end
        end
      end

    Enum.find_value(transforms, fn transform ->
      offsets =
        for {src, {tx, ty}} <- anchors, uniq: true do
          {x, y} = transform.(src)
          {tx - x, ty - y}
        end

      case offsets do
        [offset] -> {transform, offset}
        _ -> nil
      end
    end)
  end

  defp parse_graph(input) do
    for line <- String.split(input),
        [node_str, neighbors_str] = String.split(line, "-"),
        u = String.to_integer(node_str),
        neighbor_str <- String.split(neighbors_str, ","),
        v = String.to_integer(neighbor_str),
        reduce: %{} do
      acc ->
        acc
        |> Map.update(u, MapSet.new([v]), &MapSet.put(&1, v))
        |> Map.update(v, MapSet.new([u]), &MapSet.put(&1, u))
    end
  end
end
```

</details>

## さいごに

Day 6 も自力で最後まで解き切ることができました。このまま [Advent of Code 2026](https://adventofcode.com/2026) を引き続き解いていくことを楽しみたいと思います。

[Advent of Code 2026](https://adventofcode.com/2026) を解くことは、闘魂活動だと思います。

**元氣ですかーッ！ 元氣があれば、なんでもできる。ありがとー！**

---

![アピオス（畑のうなぎ）](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/a20f8e73-ba77-4bcd-8e75-1717502aaefc.png)

[^1]: 世間で広く親しまれている「あきらめたらそこで試合終了ですよ…？」は原作第27巻・インターハイ山王工業戦で桜木花道に向けたセリフですが、ここで語尾を「だよ」にしたのは、原作第8巻に描かれる三井寿の中学時代（武石中）のシーンに合わせたものです。県大会決勝、残り12秒で1点差を追う絶望的な展開のなか、コート外へ転がったボールを追って膝をつきかけていた三井に、観戦に来ていた安西先生がボールを差し出しながら「最後まで…希望を捨てちゃいかん」「あきらめたらそこで試合終了だよ」と声をかけます。この一言で奮起した三井は直後に逆転シュートを決めて優勝と MVP を掴み、「安西先生のもとでバスケがしたい」と強豪校の誘いを断って湘北高校へ進学することになる――という、Elixir のグリッド復元とは一ミリも関係のない名シーンの記憶が、Day 6 で疲れ切った頭によみがえってきました。
