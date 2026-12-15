---
title: Antigravity にスレッド名を変えてと頼んだら自分へ curl を叩いていた――ローカル API とスキルの仕組み
tags:
  - Antigravity
  - Gemini
  - AIエージェント
  - curl
  - 闘魂連鎖
private: false
updated_at: '2026-12-14T23:00:29+09:00'
id: 3c6270d644cb1694b923
organization_url_name: haw
slide: false
ignorePublish: false
posting_campaign_uuid: null
agreed_posting_campaign_term: false
---
![eyecatch.png](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/1c8e079f-c98a-49eb-8fe3-ab665dacadf9.png)


## はじめに

おはヨーグルト。こんにちは。こんばんは。
名乗るほどの者ではございませんが、闘魂家の**A**wesome YAMAUCH**I**、略して**AI**です。

この記事は、Qiita Advent Calendar 2026「Gemini & Antigravity」シリーズ 2 の 2 日目の記事です。

https://qiita.com/advent-calendar/2026/gemini-antigravity

:::note info
**この記事の結論**

* Antigravity に「このスレッドの名前を変更して」と頼むと、ローカルで動いている Language Server の HTTP+JSON API（`ConversationService`）へエージェント自身が `curl` を叩いてタイトルを書き換える。
* 呼び出し方は内蔵スキル `conversations` の `SKILL.md` に `curl` の例として書かれており、サーバーのアドレスや CSRF トークンは、エージェントが実行するシェルコマンドの環境変数として渡される。
:::

## 実際に起きたこと：スレッド名変更で curl が飛んだ

Antigravity でやり取りしていたスレッドの最後に、「このスレッドの名前を変更してください」と頼んだときのことです。

チャット画面の専用機能や組み込みのツールが呼ばれるのかと思いきや、コマンドの実行許可ダイアログに表示されたのは `curl` コマンドでした。

実際に実行されたのは、次のようなリクエストです（`conversationId` と `title` は例に置き換えています）。

```bash
curl -sS -X POST "http://$ANTIGRAVITY_LS_ADDRESS/product.v1.ConversationService/UpdateConversation" \
  -H "Content-Type: application/json" \
  -H "Connect-Protocol-Version: 1" \
  -H "x-antigravity-csrf-token: $ANTIGRAVITY_CSRF_TOKEN" \
  -d '{"conversationId": "<conversation-id>", "annotations": {"title": "新しいスレッド名"}}'
```

なお、`SKILL.md` では現在のスレッドを対象にするときは環境変数 `ANTIGRAVITY_CONVERSATION_ID` の値を `conversationId` に渡すよう案内されています（今回の実行では会話 ID を文字列で直接指定していました）。

最初は端末サンドボックス内で実行されたため、ローカルポートへの通信が遮断され `Port 50181 not allowed for HTTP` として止まりました（ポート番号は環境や起動ごとに変わります）。ユーザーがサンドボックス外での実行を許可すると、2 回目の実行でローカルサーバーに届き、返ってきた JSON の `annotations.title` が書き換わっていました。

## 裏側の仕組み：ローカル API ＋ 内蔵スキル

裏側では、Antigravity 本体がローカルで動かしている Language Server が **Connect プロトコル（HTTP+JSON）の API** を公開しています。

全体の流れを図にすると、次のようになります。

```mermaid
flowchart LR
    User["ユーザー"] -->|"スレッド名を変えて"| Agent["Antigravity エージェント"]
    Skill["内蔵スキル conversations/SKILL.md"] -.->|"curl の叩き方を参照"| Agent
    Agent -->|"curl を実行（環境変数が渡る）"| Shell["シェル実行"]
    Shell -->|"HTTP+JSON (Connect)"| LS["ローカル Language Server<br>ConversationService"]
```

実際の呼び出し方は、内蔵スキル `~/.gemini/antigravity/builtin/skills/conversations/SKILL.md` に書かれています。
リクエスト時には共通ヘッダとして次の 3 つを付けます。

* `Content-Type: application/json`
* `Connect-Protocol-Version: 1`
* `x-antigravity-csrf-token: $ANTIGRAVITY_CSRF_TOKEN`

さらに `SKILL.md` を見ると、名前変更だけでなく会話管理一式のメソッドが用意されています。

| メソッド | 役割 |
| :--- | :--- |
| `CreateConversation` | 新しいスレッドを作成する（任意の初期プロンプト送信も可） |
| `ListConversations` | スレッド一覧を取得する（プロジェクトやタグで絞り込み可） |
| `GetConversation` | 単一スレッドのメタデータ・アノテーション・実行状態を取得する |
| `UpdateConversation` | `title`、`archived`、`pinned`、`starred`、`tags` などを更新する |
| `DeleteConversation` | スレッドを完全に削除する（取り消し不可。残して隠したい場合は `UpdateConversation` で `archived: true` を使う） |

## 環境変数は誰が知っているのか

コマンドの中で使われている `$ANTIGRAVITY_LS_ADDRESS` や `$ANTIGRAVITY_CSRF_TOKEN` は、AI モデル側が具体的な値をあらかじめ知っている必要はありません。

`SKILL.md` には、エージェントが実行するシェルコマンドが `ANTIGRAVITY_LS_ADDRESS`（接続先）と `ANTIGRAVITY_CSRF_TOKEN`（CSRF トークン）を受け取ると書かれています。現在の会話 ID を示す `ANTIGRAVITY_CONVERSATION_ID`（`conversationId` に渡す値）や、プロジェクトに属している場合の `ANTIGRAVITY_PROJECT_ID` も同様です。

そのため、エージェント側はポート番号やトークンの生の値をあらかじめ把握していなくても、変数名のまま `curl` を組み立てればシェルが展開して通信できます。

一方で、普段使っている通常のターミナルにはこれらの環境変数は自動では設定されません。同じ `curl` コマンドを手元でそのまま打っても環境変数が空のため通りません（なお、先ほどの実行で最初に通信を止めたのは端末サンドボックスによるエージェント側の制限であり、通常のシェルからのアクセスを防ぐ仕組みとは別のものです）。理屈のうえではアドレスと CSRF トークンを入手できればリクエスト自体は成立しますが、通常の作業シェルにそのまま露出しているわけではないという形になっています。

## おわりに

Antigravity では、アクティブなターン内でサブエージェントを起動したりメッセージを送ったりするときは専用ツール（`invoke_subagent` と `send_message`）を使い、会話一覧の取得やタイトル更新のような操作は「ローカルに HTTP+JSON API を立てて、使い方を `SKILL.md` に `curl` の例として書いておく」という形で役割を分けていました。

エージェントが実行するシェルから起動するスクリプトや自動化でも、引き継がれた環境変数を使えば同じ API を扱えるため、理にかなった面白い設計だと感じました。

---

![アピオス（畑のうなぎ）](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/a20f8e73-ba77-4bcd-8e75-1717502aaefc.png)
