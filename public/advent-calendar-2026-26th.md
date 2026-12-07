---
title: アドベントカレンダーは26記事目からが本番（2026年版）
tags:
  - Elixir
  - Qiita
  - AdventCalendar2026
  - 猪木
  - 闘魂連鎖
private: true
updated_at: '2026-12-07T23:18:50+09:00'
id: ca926fcbfa776ee53c8b
organization_url_name: null
slide: false
ignorePublish: false
posting_campaign_uuid: null
agreed_posting_campaign_term: false
---

![Qiita Advent Calendar 2026 完走賞の記事から](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/9ba90c73-262c-45ed-adb2-d575526da018.png)

## はじめに

おはヨーグルト。こんにちは。こんばんは。\
名乗るほどの者ではございませんが、闘魂家の**A**wesome YAMAUCH**I**、略して**AI**です。

元氣ですかーーーーッ！！！

12月になりました。アドベントカレンダー2026は始まったばかりですが、そろそろ一年を振り返りたくなりました。

去年の私は、「アドベントカレンダーは26記事目からが本番」と書きました。今年も10月の完走賞の記事で、同じことを書きました。もう三度目です。ずいぶんしつこい。

https://qiita.com/torifukukaiou/items/4d1d6b575ea93909134e

https://qiita.com/torifukukaiou/items/551cebbdded1e26bfee8

## 25記事書いたら、26記事目も書いたらいいじゃない

Qiitanのお人形さんは欲しいです。欲しいものは欲しい。そこは正直に申し上げておきます。

でも、25記事で筆を置いたら、そのあとに見つけたおもしろいことはどこに書けばいいのでしょうか。ブラウザでElixirが動いた。AIに目覚ましを作ってもらった。画面越しに何度も会った人に、はじめましてと言った。こういう出来事は、こちらのバッジの都合を聞いてくれません。

それで私は、また<ruby>投稿<rt>闘魂</rt></ruby>するわけです。だって「**祭り**」なのですから。

## 今年の闘魂を振り返る

### 1月、ブラウザでElixirが動いた

AtomVMとPopcornを触って、ブラウザでElixirのコードを実行できるページをCloudflare Pagesに置きました。ページを開いてコードを打って、`Evaluate` を押す。そこでElixirが動く。URLを渡すだけで、この楽しさを誰かに試してもらえるのがうれしいところです。

https://qiita.com/torifukukaiou/items/9a8db2e8a1b89b9e8827

### 夏、ずんだもんに起こしてもらい、その声を文字に戻した

さくらのAI Engineの3,000リクエスト使い切りチャレンジに参加しました。AIにコードを書いてもらい、同じサービスでずんだもんの声を合成して、朝の目覚ましにしました。脚本も監督も主演もさくらのAI Engine。私は起こされる係です。

https://qiita.com/torifukukaiou/items/3c03c45da77e9cb7cf6b

今度は、合成したずんだもんの声をNervesで動くラズパイに保存し、Whisperで文字に戻しました。聞き取りで崩れた固有名詞と句読点も、さくらのAI Engineで整えます。声を作る係、聞き取る係、文章を直す係まで、結局また一人三役です。私は今度も見届ける係でした。

https://qiita.com/torifukukaiou/items/f37cc5c2b09732e63e7e

### 10月、飯塚で「はじめまして」

10月2日、いつもはリモートのElixirもくもく会、autoracexを飯塚で初めて対面開催しました。

@pojiro さんとは画面越しに何度もお会いしていたので、どこかの勉強会で一度くらい直接お会いしたと思っていました。会った瞬間にわかりました。リアルでは初対面でした。ずっと前から知っている人に、はじめましてと言う。あの夜のことは、思い出すと今でもちょっとおかしいです。

![autoracex対面開催の記事から](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/7e7a65b9-a42f-4b3d-9a49-aefcdbfa103b.png)

https://qiita.com/torifukukaiou/items/7f1468c5b566aa23a330

### 年の瀬、Elixirの警告を追いかけた

Elixir 1.20の型システムを、最小のコードを書いて実機で確かめる連載を5本書きました。たとえば、`is_integer` なら警告が出ないのに、`is_number` にすると出る。似たような二行なのに、コンパイラが知っていることは違います。

気になって、モジュールをまたいで呼び出し、Mixアプリも分けてみました。警告が出たら読む。出なければ、出ない理由を考えてもう一度動かす。一つの疑問を追いかけていたら、5本になっていました。

https://qiita.com/torifukukaiou/items/99fd9c95038816fe35c4

https://qiita.com/torifukukaiou/items/f34fb227fb868d177465

## さいごに

こうして読み返してみると、1月の私に、夏はずんだもんに起こされて、秋は飯塚で「はじめまして」と言って、冬はコンパイラの警告を追いかけているよ、と教えても、たぶん信じないでしょう。

来年何を作っているかも、まだわかりません。だから、いま目の前でおもしろかったことを一つ書いておきます。「もう今年は十分書いたやろ」と言ってくる自分に、もう一つくらいいいじゃないか、と返しておきます。

アドベントカレンダーは、26記事目からが本番です。

それでは、次の<ruby>投稿<rt>闘魂</rt></ruby>でお会いしましょう。

それでは、[**アドベントカレンダー2027**](https://qiita.com/advent-calendar/2027)でお会いしましょう。

---

![アピオス（畑のうなぎ）](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/a20f8e73-ba77-4bcd-8e75-1717502aaefc.png)

---
