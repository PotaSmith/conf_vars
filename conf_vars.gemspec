# frozen_string_literal: true

require_relative "lib/conf_vars/version"

Gem::Specification.new do |spec|
    spec.name = "conf_vars"
    spec.version = ConfVars::VERSION
    spec.authors = ["PotaSmith"]

    spec.summary = "Railsアプリの環境別設定値をローカルRubyファイルで管理するgem"
    # spec.description = "TODO: Write a longer description or delete this line."

    spec.homepage = "https://github.com/PotaSmith/conf_vars"
    spec.license = "MIT"
    spec.required_ruby_version = ">= 3.0.0"

    spec.metadata["homepage_uri"] = spec.homepage
    spec.metadata["source_code_uri"] = spec.homepage
    spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

    spec.files = Dir[
        "lib/**/*",
        "guide.txt",
        "LICENSE.txt",
        "README.md",
        "CHANGELOG.md",
    ]
    spec.require_paths = ["lib"]
end
