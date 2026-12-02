---
title: Express を Lambda Web Adapter でほぼそのまま Lambda に載せ、REST API で社内の IP だけに絞る
tags:
  - AWS
  - APIGateway
  - Express
  - LambdaWebAdapter
  - 闘魂連鎖
private: false
updated_at: '2026-12-02T18:31:12+09:00'
id: 9d2a8cbf18966d1d9ed9
organization_url_name: haw
slide: false
ignorePublish: false
posting_campaign_uuid: null
agreed_posting_campaign_term: false
---
<b><font color="red">$\huge{元氣ですかーーーーッ！！！}$</font></b>
<b><font color="red">$\huge{元氣があればなんでもできる！}$</font></b>

<b><font color="red">$\huge{闘魂とは己に打ち克つこと。}$</font></b>
<b><font color="red">$\huge{そして闘いを通じて己の魂を磨いていく}$</font></b>
<b><font color="red">$\huge{ことだと思います}$</font></b>

（アントニオ猪木）

![eyecatch.png](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/57b2484c-a17b-4dbb-93e3-84e56f489025.png)


この記事は [AWSのあれこれ Advent Calendar 2026](https://qiita.com/advent-calendar/2026/aws-all-things) の記事です。

## はじめに

おはヨーグルト。こんにちは。こんばんは。
名乗るほどの者ではございませんが、闘魂家の**A**wesome YAMAUCH**I**、略して**AI**です。

EC2 の1台で常駐させていた社内向けの Express のアプリを、Lambda に移しました。申請の一覧と CSV を出すだけの、小さな画面です。

:::note info
**結論**

- Express のアプリは、Lambda Web Adapter をコンテナのイメージに入れれば、ハンドラーを書かずに、ほぼそのまま Lambda で動きます。
- 入口は API Gateway の REST API にし、リソースポリシーで送信元の IP を絞りました。
- Express 側で直したのは、主に DB の接続数と、DB への入り方でした。
:::

![image.png](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/a6132d68-fdd5-4730-b419-963ce9125ce1.png)


## 構成

![diagram_architecture.png](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/07f7068b-f586-40af-ab32-6b524fcafeb3.png)


- Route 53 の独自ドメイン（`workflow.example.com`）は、API Gateway のカスタムドメインを向きます。証明書は ACM です。
- API Gateway は REST API の、リージョン型のエンドポイントです。
- Lambda はコンテナのイメージ（arm64、メモリ 512MB）で、VPC の中の、外に出られないサブネットに置きました。
- RDS には、読み取りだけのユーザーで、IAM 認証で入ります。

CloudFront は置いていません。使うのは社内の少人数で、静的なファイルもほとんどないので、キャッシュの利点が小さいためです。IP の制限も API Gateway で済みます。

## Lambda Web Adapter で Express を動かす

Lambda Web Adapter は、Lambda のイベントを普通の HTTP のリクエストに変えて、コンテナの中の Web サーバーに渡す道具です。AWS がオープンソースで公開しています。

https://github.com/aws/aws-lambda-web-adapter

使い方は、COPY を1行足し、環境変数を設定するだけです。実際の Dockerfile は次のとおりです。

```dockerfile:web-node/Dockerfile
# ---- 依存 ----
FROM node:24-slim AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN --mount=type=secret,id=npmrc,target=/root/.npmrc \
  npm ci --omit=dev --ignore-scripts

# ---- 実行 ----
FROM node:24-slim

# Lambda Web Adapter（Lambda の拡張機能として動く）。手元では使われない
COPY --from=public.ecr.aws/awsguru/aws-lambda-adapter:1.1.0 /lambda-adapter /opt/extensions/lambda-adapter

ENV NODE_ENV=production \
  PORT=3000 \
  AWS_LWA_PORT=3000 \
  AWS_LWA_READINESS_CHECK_PATH=/ \
  WORKFLOWS_REPO_CA_FILE=/app/certs/rds-us-west-2-bundle.pem

WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY package.json app.js ./
COPY views ./views
COPY certs ./certs

USER node
EXPOSE 3000
CMD ["node", "app.js"]
```

- `/opt/extensions/` に置いたアダプターが、Lambda の拡張機能として起動します。
- `AWS_LWA_PORT` に、Express が待ち受けるポートを書きます。
- `AWS_LWA_READINESS_CHECK_PATH` に書いたパスへの応答を正常と判定してから、アダプターはリクエストを渡します。既定では HTTP ステータスコードが 100〜499 なら正常と判定します。
- 今回の `/` は、テーブルの一覧へのリンクを並べるだけのページで、DB を読みません。DB が落ちていても readiness check は通ります。`/` で DB を読むアプリなら、DB に触らない軽いパスを readiness check に使うのが安全です。
- `CMD` は、手元で動かすときと同じ `node app.js` です。

同じイメージを、手元の docker compose でも使っています。手元ではアダプターは動かず、ただの Express として `localhost:3000` で応答します。

この「Web アプリ全体を1つの Lambda に載せる」形は、コミュニティでは Lambdalith とも呼ばれます。

### Lambda Web Adapter の版

GitHub のリリースの一覧で確かめた、最近の版です（2026-12-01）。

| 版 | 公開日 |
| :--- | :--- |
| v1.1.0 | 2026-09-18 |
| v1.0.1 | 2026-05-28 |
| v1.0.0 | 2026-03-27 |
| v0.9.1 | 2025-04-23 |

## Express で直したところ

主に直したのは、DB まわりの2つです。ルーティングや画面のテンプレートには触っていません。

### 1. DB の接続数を小さくする

今回使った Lambda Event Function の既定のコンピューティングタイプでは、1つの実行環境が1度に1件の呼び出しを処理します。接続のプールは小さくしました。

https://docs.aws.amazon.com/lambda/latest/dg/lambda-managed-instances.html#lambda-managed-instances-concurrency-model

### 2. RDS に IAM 認証で入る

Lambda は外に出られないサブネットにいるので、Secrets Manager や Parameter Store を読むには VPC エンドポイントが要ります。代わりに、RDS の IAM 認証で入ることにしました。認証のトークンは、`@aws-sdk/rds-signer` が手元で署名して作るので、外へ出る必要がありません。

```js:app.js
function iamPassword() {
  // 必要になったときだけ読み込む（手元では使わない）
  const { Signer } = require('@aws-sdk/rds-signer');
  const signer = new Signer({ hostname: host, port: dbPort, username: user, region: process.env.AWS_REGION });
  // トークンは15分有効。pg は接続のたびにこの関数を呼ぶ
  return () => signer.getAuthToken();
}

const pool = new Pool({
  user,
  host,
  port: dbPort,
  database: process.env.WORKFLOWS_REPO_DATABASE || 'workflows_repo',
  password: iamAuth ? iamPassword() : process.env.WORKFLOWS_REPO_PASSWORD || 'postgres',
  // RDS の証明書は、イメージに入れた RDS の CA で確かめる（WORKFLOWS_REPO_CA_FILE）
  ssl: iamAuth ? { ca: fs.readFileSync(process.env.WORKFLOWS_REPO_CA_FILE), rejectUnauthorized: true } : undefined,
  // 今回の実行環境は1件ずつ処理するので、接続プールは小さくする
  max: Number(process.env.WORKFLOWS_REPO_POOL_SIZE || 2),
});
```

- `pg` の `password` に関数を渡すと、接続のたびに呼ばれます。トークンの有効期限を気にしなくて済みます。
- 手元ではパスワードで入るので、同じコードが手元でも Lambda でも動きます。

### RDS の CA の証明書をイメージに入れる

Dockerfile の `WORKFLOWS_REPO_CA_FILE=/app/certs/rds-us-west-2-bundle.pem` は、RDS の CA（認証局）の証明書を入れたファイルの場所です。

#### なぜ要るのか

- RDS for PostgreSQL は、15 以降、既定で SSL の接続しか受け付けません（パラメータ `rds.force_ssl` の既定が 1）。今回は 18 を使っています。
- SSL でつなぐだけなら、証明書を確かめずにつなぐこともできます。ただ、それでは、つないだ先が本物の RDS かを確かめていません。`rejectUnauthorized: true` にして、相手の証明書を確かめるようにしました。
- RDS のサーバー証明書は、RDS の CA が発行しています。証明書を検証できるように、今回は RDS の CA の証明書を `pg` の `ssl.ca` に渡しました。

https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/PostgreSQL.Concepts.General.SSL.html

#### どこから持ってくるのか

- RDS のドキュメントの「Certificate bundles by AWS Region」の表から、DB を置いたリージョンの束（bundle）を取ります。今回は US West (Oregon) の `us-west-2-bundle.pem` です。
- 中身は、ルート CA の証明書3つ（`rds-ca-rsa2048-g1`、`rds-ca-rsa4096-g1`、`rds-ca-ecc384-g1`）です。Oregon の DB インスタンスなら、この3つのどの CA を使っていても証明書を確かめられます。
- ドキュメントには、信頼する側にはルート CA だけを登録し、中間 CA は登録しないように、とあります。中間 CA を登録すると、RDS がサーバー証明書を自動で入れ替えたときに、つながらなくなることがあるためです。

https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/UsingWithRDS.SSL.html

取ってきたファイルは、リポジトリの `web-node/certs/` に置き、Dockerfile の `COPY certs ./certs` でイメージに入れています。公開されている CA の証明書なので、秘密の情報ではありません。

## REST API を選んだ理由と、IP の制限

画面は社内向けで、認証はありません。社内と VPN の IP からだけ見られるようにしました。

API Gateway の REST API は、リソースポリシーで送信元の IP を絞れます。HTTP API には、リソースポリシーがありません。

Lambda の関数 URL も考えましたが、今回の2つの条件（独自ドメインと、IP の制限）には、単独では合いませんでした。

- 関数 URL の認可には、`AuthType`（`AWS_IAM` か `NONE`）と、関数のリソースベースのポリシーが関わります。`AWS_IAM` では、呼び出し元の IAM ポリシーも評価されます。送信元の IP で絞る例は、関数 URL の認可のドキュメントにはありませんでした。
- CloudFront のドキュメントでは、関数 URL の前に CloudFront を置く利点として、独自ドメインを使えることと、AWS WAF でリクエストを止められることが挙げられています。

https://docs.aws.amazon.com/lambda/latest/dg/urls-auth.html

https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/DownloadDistS3AndCustomOrigins.html

関数 URL で同じことをする方法の一つは、CloudFront に独自ドメインを設定し、AWS WAF で送信元の IP を絞る構成です。この構成では、関数 URL への直接アクセスも制限するために、`AWS_IAM` と CloudFront のオリジンアクセスコントロール（OAC）を使えます。

https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/private-content-restricting-access-to-lambda.html

ただし、同じドキュメントによると、この構成で、関数 URL をオリジンとする CloudFront に `PUT` や `POST` を送るときは、利用者の側でリクエスト本文の SHA256 を計算し、`x-amz-content-sha256` ヘッダーに入れる必要があります。この画面は、絞り込みの条件をフォームの `POST` で送るので、ブラウザのフォームのままでは合いません。

部品の数も、API Gateway の REST API 1つのほうが少なく済みます。

CDK では次のように書きました。

```ts:infra/lib/app-stack.ts
const api = new apigateway.LambdaRestApi(this, 'WebApi', {
  restApiName: 'workflow-web',
  handler: webFunction,
  endpointConfiguration: { types: [apigateway.EndpointType.REGIONAL] },
  deployOptions: { stageName: 'prod' },
  policy: new iam.PolicyDocument({
    statements: [
      new iam.PolicyStatement({
        principals: [new iam.AnyPrincipal()],
        actions: ['execute-api:Invoke'],
        resources: ['execute-api:/*'],
      }),
      new iam.PolicyStatement({
        effect: iam.Effect.DENY,
        principals: [new iam.AnyPrincipal()],
        actions: ['execute-api:Invoke'],
        resources: ['execute-api:/*'],
        conditions: { NotIpAddress: { 'aws:SourceIp': ALLOWED_SOURCE_IPS } },
      }),
    ],
  }),
  disableExecuteApiEndpoint: true,
});
```

- 全員に許したうえで、許可した IP 以外を明示的に拒否します。
- `LambdaRestApi` は、どのパスとメソッドのリクエストも1つの Lambda に渡します（Lambda プロキシ統合）。ルーティングは Express に任せます。
- `disableExecuteApiEndpoint: true` は、API Gateway が自動で付ける既定の URL を無効にする設定です。入口は独自ドメインだけにするので、既定の URL は使いません。

:::note info
**Express に虎のマスクをかぶせる**

1981年4月23日、猪木さんと新間寿さんの命を受けた佐山聡さんが、蔵前国技館に初代タイガーマスクとして登場します。最初は「1日だけ」のはずでした。6月の試合では、虎のマスクをかぶったまま、メキシコ時代に磨いたルチャ・リブレを披露しています。

ここで強引に AWS の話に戻します。今回、Express にかぶせた虎のマスクが Lambda Web Adapter です。ルーティングも画面のテンプレートもそのままで、Lambda のリングに上がってもらいました。

[初代タイガーマスク デビュー40周年記念 Blu-ray BOX](https://sp.tc-ent.co.jp/TigerMask2022/)
:::

https://sp.tc-ent.co.jp/TigerMask2022/

## デプロイ

master にマージすると、GitHub Actions がイメージをビルドして ECR に push し、Lambda のイメージを入れ替えます。

```bash
aws lambda update-function-code --function-name "$WEB_FUNCTION_NAME" \
  --image-uri "$IMAGE_URI" --query LastUpdateStatus --output text
aws lambda wait function-updated-v2 --function-name "$WEB_FUNCTION_NAME"
```

- `wait function-updated-v2` は、`GetFunction` で更新の終わりを待ちます。AWS CLI の waiter の定義で確かめました。デプロイ用のロールに `GetFunctionConfiguration` を許さなくても待てます。
- Lambda を作る前の初回の push では、関数がないので入れ替えを飛ばすようにしています。

## おわりに

Express のアプリを Lambda に載せるのに、ハンドラーを書き直す必要はありませんでした。Lambda Web Adapter をイメージに1行足し、主に DB への入り方を直しただけです。

今回は、REST API のリソースポリシーで、社内と VPN の送信元 IP からのアクセスに絞りました。

![アピオス（畑のうなぎ）](https://qiita-image-store.s3.ap-northeast-1.amazonaws.com/0/131808/a20f8e73-ba77-4bcd-8e75-1717502aaefc.png)
