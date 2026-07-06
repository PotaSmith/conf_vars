# frozen_string_literal: true

require "fileutils"
require "tmpdir"
require "yaml"

RSpec.describe ConfVars::Loader do
    before do
        @root_path = Dir.mktmpdir
        @old_rails_env = ENV["RAILS_ENV"]
        @old_rack_env = ENV["RACK_ENV"]

        ENV.delete("RAILS_ENV")
        ENV.delete("RACK_ENV")

        FileUtils.mkdir_p(File.join(@root_path, "config", "conf_vars"))
        File.write(File.join(@root_path, ".gitignore"), "/config/conf_vars/\n")
    end

    after do
        ENV["RAILS_ENV"] = @old_rails_env
        ENV["RACK_ENV"] = @old_rack_env

        FileUtils.rm_rf(@root_path)
    end

    def write_conf_vars_file(file_name, content)
        File.write(
            File.join(@root_path, "config", "conf_vars", file_name),
            content,
        )
    end

    describe "#get" do
        it "loads values for development by default" do
            write_conf_vars_file(
                "external_api.rb",
                <<~RUBY,
                    development: {
                        api_key: "dev-key",
                        endpoint: "https://dev.example.com",
                    },
                    production: {
                        api_key: "prod-key",
                        endpoint: "https://example.com",
                    },
                RUBY
            )

            loader = described_class.new(@root_path)

            expect(loader.get(:external_api, :api_key)).to eq("dev-key")
            expect(loader.get(:external_api, :endpoint)).to eq("https://dev.example.com")
        end

        it "uses RAILS_ENV when it is set" do
            ENV["RAILS_ENV"] = "production"

            write_conf_vars_file(
                "external_api.rb",
                <<~RUBY,
                    development: {
                        api_key: "dev-key",
                    },
                    production: {
                        api_key: "prod-key",
                    },
                RUBY
            )

            loader = described_class.new(@root_path)

            expect(loader.get(:external_api, :api_key)).to eq("prod-key")
        end

        it "uses RACK_ENV when RAILS_ENV is not set" do
            ENV["RACK_ENV"] = "staging"

            write_conf_vars_file(
                "external_api.rb",
                <<~RUBY,
                    development: {
                        api_key: "dev-key",
                    },
                    staging: {
                        api_key: "stg-key",
                    },
                RUBY
            )

            loader = described_class.new(@root_path)

            expect(loader.get(:external_api, :api_key)).to eq("stg-key")
        end

        it "accepts string environment keys" do
            ENV["RAILS_ENV"] = "production"

            write_conf_vars_file(
                "external_api.rb",
                <<~RUBY,
                    "production" => {
                        api_key: "prod-key",
                    },
                RUBY
            )

            loader = described_class.new(@root_path)

            expect(loader.get(:external_api, :api_key)).to eq("prod-key")
        end

        it "loads nested values" do
            write_conf_vars_file(
                "mail.rb",
                <<~RUBY,
                    development: {
                        smtp: {
                            host: "localhost",
                            port: 1025,
                        },
                    },
                RUBY
            )

            loader = described_class.new(@root_path)

            expect(loader.get(:mail, :smtp, :host)).to eq("localhost")
            expect(loader.get(:mail, :smtp, :port)).to eq(1025)
        end

        it "raises when the file key does not exist" do
            loader = described_class.new(@root_path)

            expect do
                loader.get(:missing, :api_key)
            end.to raise_error(ConfVars::Error, /conf_vars\/missing.rb が見つかりません/)
        end

        it "raises when the current environment does not exist" do
            ENV["RAILS_ENV"] = "production"

            write_conf_vars_file(
                "external_api.rb",
                <<~RUBY,
                    development: {
                        api_key: "dev-key",
                    },
                RUBY
            )

            loader = described_class.new(@root_path)

            expect do
                loader.get(:external_api, :api_key)
            end.to raise_error(ConfVars::Error, /:production の定義がありません/)
        end

        it "raises when a nested key does not exist" do
            write_conf_vars_file(
                "mail.rb",
                <<~RUBY,
                    development: {
                        smtp: {
                            host: "localhost",
                        },
                    },
                RUBY
            )

            loader = described_class.new(@root_path)

            expect do
                loader.get(:mail, :smtp, :port)
            end.to raise_error(ConfVars::Error, /:port の定義がありません/)
        end
    end

    describe "#[]" do
        it "returns the whole config hash for the file" do
            write_conf_vars_file(
                "external_api.rb",
                <<~RUBY,
                    development: {
                        api_key: "dev-key",
                    },
                    production: {
                        api_key: "prod-key",
                    },
                RUBY
            )

            loader = described_class.new(@root_path)
            config = loader[:external_api]

            expect(config[:development][:api_key]).to eq("dev-key")
            expect(config[:production][:api_key]).to eq("prod-key")
        end
    end

    describe "#get_to_yaml" do
        it "returns yaml for the current environment" do
            write_conf_vars_file(
                "database.rb",
                <<~RUBY,
                    development: {
                        primary: {
                            host: "localhost",
                            port: 5432,
                        },
                    },
                RUBY
            )

            loader = described_class.new(@root_path)
            yaml = loader.get_to_yaml(:database, :primary)

            expect(YAML.safe_load(yaml)).to eq(
                "development" => {
                    "host" => "localhost",
                    "port" => 5432,
                },
            )
        end
    end

    describe "#apply" do
        it "assigns a value to the target object" do
            target_class = Struct.new(:api_key)
            target = target_class.new

            write_conf_vars_file(
                "external_api.rb",
                <<~RUBY,
                    development: {
                        api_key: "dev-key",
                    },
                RUBY
            )

            loader = described_class.new(@root_path)
            loader.apply(:api_key, target, :external_api, :api_key)

            expect(target.api_key).to eq("dev-key")
        end

        it "skips assignment when the value is ConfVars::None" do
            target_class = Struct.new(:dsn)
            target = target_class.new("original-dsn")

            write_conf_vars_file(
                "sentry.rb",
                <<~RUBY,
                    development: {
                        dsn: ConfVars::None,
                    },
                RUBY
            )

            loader = described_class.new(@root_path)
            loader.apply(:dsn, target, :sentry, :dsn)

            expect(target.dsn).to eq("original-dsn")
        end
    end

    describe ".gitignore check" do
        it "raises when .gitignore does not exist" do
            FileUtils.rm_f(File.join(@root_path, ".gitignore"))

            expect do
                described_class.new(@root_path)
            end.to raise_error(ConfVars::Error, /\.gitignore が見つかりませんでした/)
        end

        it "raises when .gitignore does not include config/conf_vars" do
            File.write(File.join(@root_path, ".gitignore"), "/tmp/\n")

            expect do
                described_class.new(@root_path)
            end.to raise_error(ConfVars::Error, /\.gitignore に/)
        end

        it "accepts config/conf_vars without leading slash" do
            File.write(File.join(@root_path, ".gitignore"), "config/conf_vars/\n")

            expect do
                described_class.new(@root_path)
            end.not_to raise_error
        end
    end
end
