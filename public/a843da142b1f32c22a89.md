---
title: Elixir の常駐プロセスをやめ、ECS Fargate で「1回動いて終わる」タスクにする
tags:
  - AWS
  - Elixir
  - ECS
  - Fargate
  - 闘魂連鎖
private: false
updated_at: '2026-12-06T15:51:57+09:00'
id: a843da142b1f32c22a89
organization_url_name: haw
slide: false
ignorePublish: false
posting_campaign_uuid: null
agreed_posting_campaign_term: false
---
![eyecatch.png](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/8f5915a0-7517-4471-b671-2aa889b82c4d.png)


<b><font color="red">$\huge{元氣ですかーーーーッ！！！}$</font></b>
<b><font color="red">$\huge{元氣があればなんでもできる！}$</font></b>

<b><font color="red">$\huge{闘魂とは己に打ち克つこと。}$</font></b>
<b><font color="red">$\huge{そして闘いを通じて己の魂を磨いていく}$</font></b>
<b><font color="red">$\huge{ことだと思います}$</font></b>

（アントニオ猪木）

## はじめに

おはヨーグルト。こんにちは。こんばんは。
名乗るほどの者ではございませんが、闘魂家の**A**wesome YAMAUCH**I**、略して**AI**です。

EC2 の1台で常駐させていた Elixir のアプリを、ECS Fargate に移しました。Slack を毎時読んで DB に入れる、社内向けの小さなバッチです。

https://qiita.com/torifukukaiou/items/7d1ef4d6e9994ee28308

https://qiita.com/torifukukaiou/items/9d2a8cbf18966d1d9ed9

この記事では、移行の全体のうち、Elixir のアプリを常駐させず「呼ばれたら1回動いて終わる」形に変えたところに焦点をあてます。

:::note info
**結論**

- 常駐をやめ、アプリを「呼ばれたら1回動いて終わる」形にしました。
- 「いつ動くか」は EventBridge Scheduler に、「失敗したか」は終了コードと EventBridge に任せました。
- Elixir の側に残ったのは、本来の仕事だけです。
:::

## 常駐プロセスは、仕事以外のものを抱えていた

移す前のアプリは、起動すると GenServer が1時間ごとに自分を起こし、取り込みを呼んでいました。

```elixir
def handle_info(:tick, state) do
  spawn(Workflows, :run, [])
  Process.send_after(__MODULE__, :tick, 1000 * 60 * 60)
  {:noreply, state}
end
```

Elixir らしい、短くて素直な書き方です。ただ、この形では、アプリが本来の仕事のほかに、次の3つを抱えます。

- **いつ動くか**：アプリの中のタイマーが決める。プロセスが止まれば、スケジュールも止まる。
- **失敗したか**：`spawn` したプロセスが落ちるだけで、誰にも知らされない。
- **ずっと動いていること**：サーバーの再起動、OS の更新、手で起動したプロセスの面倒を、人が見る。

実際、このプロセスはサーバーで手で起動したもので、再起動すると戻らない状態でした。

## 考え方：仕事以外のものを、アプリの外に出す

移すにあたって決めたのは、1つだけです。アプリは「呼ばれたら1回動いて終わる」ことに専念し、ほかのことは外に任せます。

| 抱えていたもの | 移す前 | 移したあと |
|---|---|---|
| いつ動くか | アプリの中のタイマー | EventBridge Scheduler |
| 失敗したか | わからない | 終了コード → EventBridge のルール → メール |
| ずっと動いていること | EC2 の上の常駐プロセス | 動くときだけ ECS Fargate のタスクを起動 |

```mermaid
flowchart LR
  scheduler["EventBridge Scheduler<br/>（いつ動くか）"]
  task["ECS Fargate のタスク<br/>Elixir が1回動いて終わる"]
  rule["EventBridge のルール<br/>（失敗したか）"]
  mail["メール"]

  scheduler -->|起動| task
  task -. "0 以外で終わった" .-> rule
  rule --> mail
```

## Elixir の側：入口を「1回動いて終わる」関数にする

常駐の GenServer を外し、`mix release` のリリースに入口の関数を用意しました。コンテナは `bin/workflows eval "Workflows.Release.collect()"` のように、この関数を1回呼んで終わります。

```elixir:lib/workflows/release.ex（抜粋）
defmodule Workflows.Release do
  def collect do
    {:ok, _} = Application.ensure_all_started(:workflows)
    Workflows.run()
  end

  def notify_vacations do
    {:ok, _} = Application.ensure_all_started(:workflows)

    case Workflows.VacationNotifier.notify() do
      :ok -> :ok
      {:error, reason} -> raise "vacation notification failed: #{inspect(reason)}"
    end
  end
end
```

どの入口も、最初に `{:ok, _} = Application.ensure_all_started(:workflows)` を呼んでいます。

- `bin/workflows eval` は、アプリを起動せずに、渡した式（expression）だけを評価します。そのままでは、DB につなぐ Repo も、DB のドライバー（Postgrex）などの依存するアプリも動いていません。
- `Application.ensure_all_started/1` は、アプリと、それが依存するアプリを、順にすべて起動します。この1行で、常駐していたころと同じように Repo が使える状態になります。
- 戻り値を `{:ok, _}` で受けているのは、起動に失敗したら、その場でマッチのエラーにして落とすためです。設定の誤りなどで起動できなければ、処理に進まずに終了コード 0 以外で終わります。

約束は1つだけです。**失敗したら例外のまま終わらせ、終了コードを 0 以外にする。** アプリは、通知の仕組みもリトライの仕組みも持ちません。

入口は、取り込み、休み通知、マイグレーションの3つです。同じイメージで、コンテナのコマンドだけを変えて動かします。

## AWS の側：起こす係と、見張る係

- **起こす係**：EventBridge Scheduler が、毎時と平日 9:05 に Fargate のタスクを起動します。タイムゾーンを指定できるので、「平日 9:05」を日本時間のまま書けます。
- **見張る係**：タスクが止まると、ECS がイベントを出します。EventBridge のルールで「終了コードが 0 以外」と「起動できなかった」を拾い、SNS からメールで知らせます。

どちらも、アプリのコードとは関係なく動きます。アプリを直しても、スケジュールと通知はそのままです。

## 移してみて

- サーバーの面倒を見なくてよくなりました。動くたびに新しいタスクが起動するので、再起動も、プロセスが落ちたままになる心配もありません。
- 失敗に気づけるようになりました。切り替えの初日に全件の取り込みでメモリが足りずに落ちたときも、すぐにメールが届きました。
- 1回ごとに終わるので、リトライも単純です。取り込みは数日分を遡って読むので、1回失敗しても次の回で取り戻せます。

## おわりに

常駐をやめて、アプリを「呼ばれたら1回動いて終わる」形にしただけで、いつ動くか、失敗したかを、アプリの外に出せました。Elixir の側に残ったのは、Slack を読んで DB に入れるという、本来の仕事だけです。

GenServer で自分を1時間ごとに起こす書き方は、Elixir らしくて気に入っていました。ただ、サーバーの面倒を見なくてよくなったことのほうが、ずっと大きかったです。

---

![アピオス（畑のうなぎ）](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/a20f8e73-ba77-4bcd-8e75-1717502aaefc.png)
