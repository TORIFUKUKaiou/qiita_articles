---
title: Google AI Studio でさくっと作り、Claude でじっくり添削する：pr-dash ブラウザ版の実録
tags:
  - GoogleAIStudio
  - Claude
  - Gemini
  - GitHub
  - 闘魂連鎖
private: false
updated_at: '2026-12-06T15:20:26+09:00'
id: 96a4e92c9b85524ae52c
organization_url_name: haw
slide: false
ignorePublish: false
posting_campaign_uuid: null
agreed_posting_campaign_term: false
---
![eyecatch.png](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/2b3563f7-ecdc-4192-b3e9-658bdb9933e0.png)


## 🥊 はじめに：CLI を、グラフィカルにしたくなった

おはヨーグルト。こんにちは。こんばんは。
名乗るほどの者ではございませんが、闘魂家の**A**wesome YAMAUCH**I**、略して**AI**です。

![](https://qiita-user-contents.imgix.net/https%3A%2F%2Fqiita-image-store.s3.ap-northeast-1.amazonaws.com%2F0%2F131808%2F6c23508e-bc03-4422-a8ae-51063c29bee8.png?ixlib=rb-4.1.1&auto=format&gif-q=60&q=75&s=4223a4f00520a161b5589a6f203fb2f3)

前作で、Dependabot 通知の海を泳ぎ切るために、`gh` + Python rich で PR ダッシュボード `pr-dash` を作った。

https://qiita.com/torifukukaiou/items/d50a134600ee010543e7

ターミナルでサッと見られる。便利だ。毎日使っている。
だが、人間は欲深い。使っているうちに、こう思った。

「これ、グラフィカルにしたい」

そうだ、Google AI Studio を使おう。

今回の登場人物はふたり。

- サガ：Google AI Studio の Gemini 4 Neon。双子座。数分で立派なアプリを作る。
- トキ：Claude。作られたコードを読み解き、手直しする。

:::note info
Google AI Studio でさくっと原型を作り、GitHub に書き出して、Claude でじっくり添削する。直したコードは AI Studio に sync で取り込める。
:::




## 🛠️ サガ（Google AI Studio）でさくっと作る

pr-dash の機能をそのまま仕様にして、AI Studio に渡した。プロンプトはトキに書かせた。全文はこちら。

````text
GitHub のオープンな Pull Request を、複数のリポジトリからまとめて一覧表示する Web アプリを作ってください。ブラウザだけで動く1ページのアプリにしてください。

## データの取得
- GitHub REST API を、ブラウザから直接 fetch で呼んでください。
  GET https://api.github.com/repos/{owner}/{repo}/pulls?state=open&per_page={件数}
  ヘッダー: Authorization: Bearer {トークン}、Accept: application/vnd.github+json
- 対象リポジトリはすべて並列で取得してください。同時に送るリクエストは10件までにしてください。
- 1リポジトリあたりの取得件数は画面で変えられるようにしてください（初期値は20、上限は100）。
- 1つのリポジトリで失敗しても、ほかのリポジトリの表示は続けてください。失敗したリポジトリには、HTTP ステータスとエラーメッセージを赤で表示してください。

## トークン
- 画面上部に、トークンを入力する欄（type=password）を置いてください。
- トークンはメモリ上にだけ持ってください。localStorage、sessionStorage、Cookie、URL には保存しないでください。
- トークンは api.github.com 以外には一切送らないでください。外部のライブラリ、CDN、解析ツールも読み込まないでください。

## 対象リポジトリの設定
- 次の形式の JSON を貼り付けて読み込めるようにしてください。
  {"repositories": ["owner/repo", "owner/repo"]}
- 画面から「owner/repo」を1件ずつ追加・削除できるようにしてください。重複は追加しないでください。
- リポジトリの一覧は localStorage に保存し、同じ形式の JSON で書き出せるようにしてください。

## 表示
- リポジトリごとにカードを1枚表示してください。カードの見出しは「✓ owner/repo（N open PRs）」にしてください。失敗したときは「✗ owner/repo」にしてください。
- PR が0件のリポジトリは「No open PRs」と薄い字で表示してください。
- PR は表形式で、列は次の順にしてください。
  1. PR 番号（#123 の形。クリックで html_url を新しいタブで開く）
  2. タイトル（クリックで html_url を新しいタブで開く）
  3. 作成者（user.login）
  4. 作成からの経過時間（created_at から計算。just now / 5m ago / 3h ago / 12d ago / 4mo ago / 2y ago の形式。30日を1か月、365日を1年として計算）
  5. ラベル（labels[].name を、labels[].color の背景色のバッジで表示。文字色は背景の明るさで黒か白を選ぶ。明るさ = 0.299R + 0.587G + 0.114B が128より大きければ黒）
- 作成者がボット（user.type が "Bot"、または名前に dependabot を含む）の行は、全体を薄い色にして、作成者名の前に 🤖 を付けてください。
- 「ボットを除外」のチェックボックスを置いてください。オンのときはボットの PR を非表示にし、見出しの件数もそれに合わせてください。
- 「更新」ボタンで、全リポジトリを取得し直せるようにしてください。取得中はわかるように表示してください。

## その他
- 画面の文言は日本語にしてください（列名など短いものは英語のままで構いません）。
- 書き込み系の API（POST、PATCH、PUT、DELETE）は一切呼ばないでください。
````

サガは4分30秒で作り上げた。

![dashboard.png](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/65600517-7acf-4a16-9850-58e71ce9e69c.png)

リポジトリごとのカードに、オープンな PR が並ぶ。ラベルの色も、ボットの薄表示も、pr-dash と同じだ。前作で人間が注入した「魂」は、仕様に書けばそのまま再現される。


## 🔑 トークンはお手軽に classic PAT で

private リポジトリの PR を読むには、GitHub のトークンが要る。
ここはお手軽に、classic の Personal access token（`repo` スコープ）で試した。

:::note warn
classic PAT の `repo` スコープは、読み取りだけでなく書き込みもできる権限だ。リポジトリも絞れない。
期限は短めにして、アプリやトークンを人に渡さないこと。
:::

## 📦 トキ（Claude）にじっくり読ませる

動いた。だが、中身はどうなっているのか。
AI Studio からソースを zip でダウンロードし、トキに渡して全部読んでもらった。

### 表の顔：プロンプトどおりの、ブラウザだけで動くアプリ

まず、いちばん気になっていたトークンの扱い。ここはプロンプトで指示したとおりに実装されていた。

このアプリにはサーバー側の処理がない。HTML と JavaScript を読み込んだあとは、すべてブラウザの中で動く。

```mermaid
flowchart LR
    U["ブラウザ（トークン入力）"] -- "GET（PR の一覧）" --> G["api.github.com"]
    S["配信元サーバー"] -- "HTML / JS / CSS だけ" --> U
```

- 入力したトークンは、React の state、つまりブラウザのメモリに入るだけ。localStorage にも Cookie にも URL にも書かない。localStorage に保存するのは、リポジトリの一覧だけだ。
- 通信はブラウザ発で、宛先は api.github.com だけ。`fetch` はコード全体で1か所しかなく、メソッドは GET だけだ。
- アプリを配信しているサーバーには、トークンは届かない。サーバーの仕事は、HTML と JavaScript と CSS を返すことだけだ。
- 外部のライブラリや CDN、解析ツールも読み込んでいない。

```ts:src/utils/github.ts
  const trimmedToken = token.trim();
  if (trimmedToken.length > 0) {
    headers.Authorization = `Bearer ${trimmedToken}`;
  }

  try {
    // Strictly read-only GET request directly to api.github.com
    const response = await fetch(url, {
      method: 'GET',
      headers,
      signal,
    });
```

コードの中には、指示を読んだ跡がコメントとして残っていた。

```ts:src/App.tsx
  // Token is strictly held in React memory only — never written to storage, cookies, or URL.
  const [token, setToken] = useState('');
```

```ts:src/utils/repositories.ts
    // Only the repository list is saved in localStorage — never the GitHub token.
```

DevTools の Network タブでも、更新を押して飛ぶのは api.github.com へのリクエストだけだった。

### 裏の顔：サーバーで Gemini を呼ぶアプリのひな形

ところが、同じソースの別のファイルには、まったく違うアプリの姿があった。

- `package.json` に、使っていない依存が山盛り。`@google/genai`（Gemini の SDK）、`express`、`dotenv`、`motion`、`lucide-react` など。どこからも import されていない。
- `metadata.json` には `MAJOR_CAPABILITY_SERVER_SIDE_GEMINI_API`。サーバー側で Gemini API を使うアプリだと名乗っている。
- `.env.example` は、`GEMINI_API_KEY` を設定せよと言う。
- `package.json` の `clean` スクリプトは、存在しない `server.js` を消そうとする。
- パッケージ名は `react-example` のまま。

ブラウザだけで動き、Gemini を一度も呼ばないアプリが、ファイルによっては「サーバーで Gemini を呼ぶ Express アプリ」の顔をしている。AI Studio のひな形の名残だ。

教皇の仮面をかぶって聖域を治めた、双子座のサガを思い出す。表の顔は、プロンプトに忠実な、まっとうなアプリ。仮面の下には、別のアプリの設定が眠っていた。

もう1つ、小さなバグもあった。カードの要素 ID を、リポジトリ名の記号を `_` に置き換えて作っているので、`a/b-c` と `a/b.c` が同じ ID になる。

## 🔁 GitHub に書き出して、添削を push

AI Studio には GitHub 連携がある。ボタンひとつでリポジトリを作れた。

https://github.com/TORIFUKUKaiou/pr-dash-web

これを手元に clone して、トキに直させた。

- 使っていない依存を外す
- Gemini 向けの設定（`metadata.json` の指定、`.env.example`）を消す。ただし `metadata.json` の指定は、消したあとで AI Studio 側にまた入れられた
- パッケージ名を `pr-dash-web` にする
- カードの ID を `encodeURIComponent` で作り、重ならないようにする

```ts:src/App.tsx
function getCardElementId(repo: string): string {
  // encodeURIComponent keeps distinct repo names distinct (e.g. "a/b-c" vs "a/b.c").
  return `repo-card-${encodeURIComponent(repo)}`;
}
```

あわせて、`.npmrc` を置いて、依存は [Takumi Guard](https://flatt.tech/takumi/features/guard) 経由で取るようにした。

```ini:.npmrc
engine-strict=true
ignore-scripts=true
audit=true
min-release-age=7
registry=https://npm.flatt.tech
```

この状態で `npm install --package-lock-only` を実行し、`package-lock.json` を作った。依存はすべて `npm.flatt.tech` から解決されている。`min-release-age=7` も効いていて、公開から7日たっていない vite 8.4.1 を避けて、8.4.0 が選ばれた。

PR を作って、マージ。

## 🤔 sync した。でも、本当に最新で動いてる？

AI Studio 側で GitHub から sync した。アプリは動いている。

……だが、待ってほしい。
このプレビューは、本当に最新のコードで動いているのか？

画面は何も変わっていない。依存を外しても、パッケージ名を変えても、ID を直しても、見た目は同じだ。

確かめる方法はある。UI をあからさまに変えて sync し、変わったかを見る。
一番はっきりする。だが、ダサい。

## 🎯 添削の痕跡で確かめる

トキに聞くと、さっき直したカードの ID を見ればわかるという。DevTools でカードの id を見ると、新しいコードの形（`/` が `%2F`）になっていた。ビンゴ！

## 🎁 これ、作らなくてもよかった？

ここまで来て、ふと思った。これ、自分で作らなくてもよかったのではないか。

GitHub には公式の PR ダッシュボードがある。検索条件をビューとして保存しておけば、複数リポジトリのオープンな PR を一覧できる。

https://github.blog/changelog/2026-07-09-new-pull-requests-dashboard-is-now-generally-available

それでも、リポジトリごとにカードで分けて並べてくれるのは、pr-dash ならではだ。前作から変わらない、ここが私のこだわりだ。

ソースコードは公開している。少し早いクリスマスプレゼントだ。手元で動かしてみてほしい。

https://github.com/TORIFUKUKaiou/pr-dash-web

```bash
git clone https://github.com/TORIFUKUKaiou/pr-dash-web.git
cd pr-dash-web
npm ci
npm run dev
```

依存は `.npmrc` のとおり、Takumi Guard 経由で取得される。

## 🥊 まとめ：サガがさくっと作り、トキがじっくり添削する

- Google AI Studio（サガ）は、仕様を渡せば数分で動く原型を作ってくれる。トークンの扱いのような肝心なところも、プロンプトに書けばそのとおりに作る。だが、仮面の下には、ひな形の名残が眠っている。
- 添削は GitHub に書き出して、手元の生成 AI（トキ）にじっくりさせる。AI Studio 側は sync すれば最新を取り込める。
- 取り込めたかどうかは、見た目を変えなくても確かめられる。添削で直したコードの痕跡（今回は HTML 要素の ID）を見ればいい。

原型を作る者と、読み解いて直す者。ふたりの拳が合わさって、ひとつのアプリになった。

**元氣ですかーッ！ 元氣があれば、なんでもできる。ありがとー！**

---

![アピオス（畑のうなぎ）](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/a20f8e73-ba77-4bcd-8e75-1717502aaefc.png)
