# ConfVars

[English](./README.md) | [日本語](./README.ja.md)

ConfVars is a small gem for managing Rails application configuration values by environment using Ruby files under `config/conf_vars/`.

It separates API keys, passwords, external service endpoint URLs, and similar values from the application code, and treats them as local configuration files. If `config/conf_vars/` is not listed in `.gitignore`, ConfVars raises an error during initialization, making it harder to accidentally commit sensitive values to Git.

This gem is not a replacement for encrypted credentials management. It is a mechanism for keeping values in local configuration files that are easy to read from a Rails application, while sharing only sample files through Git.

## Installation

Add this to your Gemfile.

```ruby
gem "conf_vars", git: "https://github.com/PotaSmith/conf_vars.git", tag: "v0.1.1"
```

To use the latest development version directly, specify `branch: "main"`.

```ruby
gem "conf_vars", git: "https://github.com/PotaSmith/conf_vars.git", branch: "main"
```

Or use a local path.

```ruby
gem "conf_vars", path: "/path/to/conf_vars"
```

Then run bundle install as usual.

```bash
bundle install
```

## Setup

First, add `config/conf_vars/` to the application's `.gitignore`.

```gitignore
/config/conf_vars/
```

If this setting is missing, ConfVars raises an error during initialization.

If files under `config/conf_vars/` have already been added to Git, adding `.gitignore` is not enough to stop tracking them. In that case, remove them from Git tracking on the application side using `git rm --cached` or a similar command.

## Configuration files

Configuration files are placed under `config/conf_vars/` in the application.

```text
config/
└── conf_vars/
    ├── external_api.rb
    ├── mail.rb
    └── database.rb
```

The file name without the extension becomes the key used by ConfVars. For example, `config/conf_vars/external_api.rb` is referenced as `:external_api`.

Each file contains the body of a Hash keyed by environment name. The whole file does not need to be wrapped in `{}`.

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

The environment is resolved in this order: `RAILS_ENV`, `RACK_ENV`, then `development`.

Nested Hash values can be written as-is.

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

In a Rails application, the Railtie calls `ConfVars.setup!` during `before_configuration`. In normal Rails usage, manual initialization is not required.

Use `ConfVars.get` to retrieve values.

```ruby
ConfVars.get(:external_api, :api_key)
ConfVars.get(:mail, :smtp, :host)
```

Use `ConfVars[]` to retrieve the whole Hash for a configuration file.

```ruby
ConfVars[:external_api]
```

Use `ConfVars.get_to_yaml` to retrieve the current environment's value as a YAML string.

```ruby
ConfVars.get_to_yaml(:database)
ConfVars.get_to_yaml(:database, :primary)
```

Use `ConfVars.apply` to pass a value directly to a setter on a target object.

```ruby
ConfVars.apply(:dsn, Sentry, :sentry, :dsn)
ConfVars.apply(:smtp_password, SomeMailer, :mail, :smtp, :password)
```

This is roughly equivalent to the following.

```ruby
Sentry.dsn = ConfVars.get(:sentry, :dsn)
```

## ConfVars::None

Use `ConfVars::None` when you want to explicitly say that no value should be set in a given environment.

```ruby
development: {
    sentry_dsn: ConfVars::None,
},
production: {
    sentry_dsn: "https://example@sentry.io/12345",
},
```

With `ConfVars.get`, `ConfVars::None` is returned as-is.

```ruby
ConfVars.get(:sentry, :sentry_dsn)
# => ConfVars::None
```

With `ConfVars.apply`, if the value is `ConfVars::None`, the setter call is skipped.

```ruby
ConfVars.apply(:dsn, Sentry, :sentry, :sentry_dsn)
```

## Sample files

Because `config/conf_vars/` is excluded from Git tracking, people who newly clone the repository will not have the actual configuration files.

Instead, shared sample files can be generated under `config/conf_vars.sample/`. This directory is intended to be committed to Git.

Use the following task to generate a sample for a single file.

```bash
rake conf_vars:generate_sample FILE=external_api.rb
```

Use the following task to generate samples for all configuration files.

```bash
rake conf_vars:generate_sample_all
```

In the generated samples, actual values are replaced with `String`, `Numeric`, `Boolean`, `ConfVars::None`, and similar placeholders.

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

A person who newly clones the repository should copy the sample file into `config/conf_vars/` and fill in the actual values.

```bash
mkdir -p config/conf_vars
cp config/conf_vars.sample/external_api.rb config/conf_vars/external_api.rb
```

## Non-Rails usage

When using ConfVars outside Rails, call `ConfVars.setup!` manually.

```ruby
require "conf_vars"

ConfVars.setup!
ConfVars.get(:external_api, :api_key)
```

By default, ConfVars reads `config/conf_vars/` under the current directory. To use another root path, pass it as an argument.

```ruby
ConfVars.setup!("/path/to/app")
```

## Errors

Common errors are as follows.

| Message | Meaning |
| --- | --- |
| `ConfVars.setup! が呼ばれていません` | `setup!` has not been called outside Rails. |
| `conf_vars/xxx.rb が見つかりません` | The specified configuration file does not exist. |
| `:production の定義がありません` | The configuration file does not define the current environment key. |
| `.gitignore に ... が含まれていません` | `config/conf_vars/` is not excluded from Git tracking. |

## Development

```bash
bundle install
bundle exec rake spec
```

## License

MIT License.
