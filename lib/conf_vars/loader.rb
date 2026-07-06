# frozen_string_literal: true

module ConfVars
    class Loader
        def initialize(root_path)
            if root_path.nil?
                if defined?(Rails) && Rails.respond_to?(:root) && !Rails.root.nil?
                    @root = Rails.root
                else
                    @root = Pathname.new(Dir.pwd)
                end
            else
                @root = Pathname.new(root_path)
            end

            @env = (ENV["RAILS_ENV"] || ENV["RACK_ENV"] || "development").to_sym
            @config = Dir[@root.join("config", "conf_vars", "*.rb")].each_with_object({}) do |file, hash|
                key = File.basename(file, ".rb").to_sym
                hash[key] = Module.new.module_eval("{#{File.read(file)}}", __FILE__, __LINE__)
            end
            check_gitignore!
        end

        def [](key)
            raise ConfVars::Error, "conf_vars/#{key}.rb が見つかりません" unless @config.key?(key)

            @config[key]
        end

        def get(key, *path)
            dig_value(key, *path)
        end

        def get_to_yaml(key, *path)
            { @env.to_s => deep_stringify_keys(dig_value(key, *path)) }.to_yaml
        end

        def apply(method_name, target, key, *path)
            value = dig_value(key, *path, skip_none: true)
            return if value == ConfVars::None

            target.public_send("#{method_name}=", value)
        end

        private

        def dig_value(key, *path, skip_none: false)
            raise ConfVars::Error, "conf_vars/#{key}.rb が見つかりません" unless @config.key?(key)

            value = @config[key][@env]
            value = @config[key][@env.to_s] if value.nil?
            raise ConfVars::Error, "conf_vars/#{key}.rb に :#{@env} の定義がありません" if value.nil?

            return ConfVars::None if value == ConfVars::None && skip_none

            traversed = []
            path.map(&:to_sym).each do |k|
                unless value.is_a?(Hash) && value.key?(k)
                    raise ConfVars::Error, "conf_vars/#{key}.rb の :#{@env}#{traversed.map { |p| "[:#{p}]" }.join} に :#{k} の定義がありません"
                end

                traversed << k
                value = value[k]
                return ConfVars::None if value == ConfVars::None && skip_none
            end
            value
        end

        def deep_stringify_keys(obj)
            case obj
            when Hash
                obj.transform_keys(&:to_s).transform_values { |v| deep_stringify_keys(v) }
            else
                obj
            end
        end

        CONF_VARS_GITIGNORE_ENTRIES = [
            "/config/conf_vars/",
            "/config/conf_vars",
            "config/conf_vars/",
            "config/conf_vars",
        ].freeze

        def check_gitignore!
            gitignore_path = @root.join(".gitignore")
            unless gitignore_path.exist?
                raise ConfVars::Error, ".gitignore が見つかりませんでした。conf_vars/ が git で管理されていないか確認してください。"
            end

            lines = File.readlines(gitignore_path).map(&:strip)
            meaningful_lines = lines.reject { |line| line.start_with?("#") || line.empty? }
            covered = meaningful_lines.any? { |line| CONF_VARS_GITIGNORE_ENTRIES.include?(line) }

            unless covered
                entry_list = CONF_VARS_GITIGNORE_ENTRIES.join(" または ")
                raise ConfVars::Error, ".gitignore に #{entry_list} が含まれていません。機密情報が git で管理される可能性があります。"
            end
        end
    end
end

# サンプルを作る時は
# rake conf_vars:generate_sample
