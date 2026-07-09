# ConfVars

[English](./README.md) | [日本語](./README.ja.md)

ConfVars は、Rails アプリの設定値を `config/conf_vars/` 以下の Ruby ファイルで環境ごとに管理するための小さな gem です。

API キー、パスワード、外部サービスのエンドポイント URL などをアプリ本体のコードから分離し、ローカルの設定ファイルとして扱います。`config/conf_vars/` が `.gitignore` に含まれていない場合は初期化時にエラーにするため、機密値を Git に入れてしまう事故を起こしにくくします。

この gem は、暗号化された credentials 管理の置き換えではありません。値を「Rails アプリから読みやすいローカル設定ファイル」として置き、サンプルファイルだけを Git で共有するための仕組みです。

## Installation

Gemfile に追加します。

```ruby
gem "conf_vars", git: "https://github.com/PotaSmith/conf_vars.git", tag: "v0.1.1"
```

開発中の最新版を直接使う場合は `branch: "main"` を指定できます。

```ruby
gem "conf_vars", git: "https://github.com/PotaSmith/conf_vars.git", branch: "main"
```

または、ローカルで使う場合。

```ruby
gem "conf_vars", path: "/path/to/conf_vars"
```

その後、通常通り bundle install します。

```bash
bundle install
```

## Setup

まず、アプリ側の `.gitignore` に `config/conf_vars/` を追加します。

```gitignore
/config/conf_vars/
```

この設定がない場合、ConfVars は初期化時にエラーになります。

既に `config/conf_vars/` 配下のファイルを Git に追加してしまっている場合は、`.gitignore` を追加するだけでは追跡対象から外れません。その場合は、アプリ側で `git rm --cached` などを使って追跡対象から外してください。

## Configuration files

設定ファイルはアプリ側の `config/conf_vars/` に置きます。

```text
config/
└── conf_vars/
    ├── external_api.rb
    ├── mail.rb
    └── database.rb
```

ファイル名から拡張子を除いた名前が、ConfVars で参照するキーになります。たとえば `config/conf_vars/external_api.rb` は `:external_api` で参照します。

各ファイルには、環境名をキーにした Hash の中身を書きます。ファイル全体を `{}` で囲む必要はありません。

```ruby
development: {
    api_key:  "dev-key",
    endpoint: "https://sandbox.example.com",
},
production: {
    api_key:  "production-key",
    endpoint: "https://api.example.com",
},
```

環境名は `RAILS_ENV`、`RACK_ENV`、`development` の順で決まります。

ネストした Hash もそのまま書けます。

```ruby
development: {
    smtp: {
        host:     "localhost",
        port:     1025,
        password: "dev-password",
    },
},
production: {
    smtp: {
        host:     "smtp.example.com",
        port:     587,
        password: "production-password",
    },
},
```

## Usage

Rails アプリでは Railtie により `before_configuration` のタイミングで `ConfVars.setup!` が呼ばれます。そのため、通常は手動で初期化する必要はありません。

値を取得するには `ConfVars.get` を使います。

```ruby
ConfVars.get(:external_api, :api_key)
ConfVars.get(:mail, :smtp, :host)
```

ファイル全体の Hash を取得する場合は `ConfVars[]` を使います。

```ruby
ConfVars[:external_api]
```

現在の環境の値を YAML 文字列として取得する場合は `ConfVars.get_to_yaml` を使います。

```ruby
ConfVars.get_to_yaml(:database)
ConfVars.get_to_yaml(:database, :primary)
```

対象オブジェクトの setter に値を直接渡す場合は `ConfVars.apply` を使います。

```ruby
ConfVars.apply(:dsn, Sentry, :sentry, :dsn)
ConfVars.apply(:smtp_password, SomeMailer, :mail, :smtp, :password)
```

これは次の処理に近いものです。

```ruby
Sentry.dsn = ConfVars.get(:sentry, :dsn)
```

## ConfVars::None

環境によって「値を設定しない」ことを明示したい場合は `ConfVars::None` を使います。

```ruby
development: {
    sentry_dsn: ConfVars::None,
},
production: {
    sentry_dsn: "https://example@sentry.io/12345",
},
```

`ConfVars.get` では `ConfVars::None` がそのまま返ります。

```ruby
ConfVars.get(:sentry, :sentry_dsn)
# => ConfVars::None
```

`ConfVars.apply` では、値が `ConfVars::None` の場合は setter 呼び出しをスキップします。

```ruby
ConfVars.apply(:dsn, Sentry, :sentry, :sentry_dsn)
```

## Sample files

`config/conf_vars/` は Git 管理対象外にするため、新しくリポジトリを clone した人には実設定ファイルがありません。

その代わりに、共有用のサンプルファイルを `config/conf_vars.sample/` に生成できます。このディレクトリは Git に含める想定です。

特定のファイルだけ生成する場合は次のタスクを使います。

```bash
rake conf_vars:generate_sample FILE=external_api.rb
```

すべての設定ファイルに対して生成する場合は次のタスクを使います。

```bash
rake conf_vars:generate_sample_all
```

生成されるサンプルでは、実際の値は `String`、`Numeric`、`Boolean`、`ConfVars::None` などに置き換えられます。

```ruby
{
    development: {
        api_key:      "String",
        retry_count:  "Numeric",
        enabled:      "Boolean",
        sentry_dsn:   "ConfVars::None",
    },
}
```

新しく clone した人は、サンプルファイルを `config/conf_vars/` にコピーして実際の値を入れます。

```bash
mkdir -p config/conf_vars
cp config/conf_vars.sample/external_api.rb config/conf_vars/external_api.rb
```

## Non-Rails usage

Rails 以外で使う場合は、手動で `ConfVars.setup!` を呼びます。

```ruby
require "conf_vars"

ConfVars.setup!
ConfVars.get(:external_api, :api_key)
```

デフォルトではカレントディレクトリ配下の `config/conf_vars/` を読みます。別の root path を使う場合は引数で指定できます。

```ruby
ConfVars.setup!("/path/to/app")
```

## Errors

代表的なエラーは次の通りです。

| Message | Meaning |
| --- | --- |
| `ConfVars.setup! が呼ばれていません` | Rails 以外の環境で `setup!` が呼ばれていません。 |
| `conf_vars/xxx.rb が見つかりません` | 指定した設定ファイルが存在しません。 |
| `:production の定義がありません` | 現在の環境に対応するキーが設定ファイル内にありません。 |
| `.gitignore に ... が含まれていません` | `config/conf_vars/` が Git 管理対象外になっていません。 |

## Development

```bash
bundle install
bundle exec rake spec
```

## License

MIT License.
