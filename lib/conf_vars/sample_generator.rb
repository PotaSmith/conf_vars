# frozen_string_literal: true

module ConfVars
    module SampleGenerator
        def self.generate_sample_file(source_path, sample_path)
            content = Module.new.module_eval("{#{File.read(source_path)}}", __FILE__, __LINE__)
            blanked = blank_values(content)
            File.write(sample_path, "#{hash_to_ruby(blanked)}\n")
            puts "Generated #{sample_path}"
        end

        def self.blank_values(hash)
            hash.transform_values do |v|
                case v
                when Hash then blank_values(v)
                when TrueClass, FalseClass then "Boolean"
                when Numeric then "Numeric"
                when ConfVars::None then "ConfVars::None"
                else "String"
                end
            end
        end

        def self.hash_to_ruby(hash, depth = 0)
            pad  = "    " * depth
            ipad = "    " * (depth + 1)
            lines = hash.map do |k, v|
                val = v.is_a?(Hash) ? hash_to_ruby(v, depth + 1) : v.inspect
                "#{ipad}#{k}: #{val},"
            end
            "{\n#{lines.join("\n")}\n#{pad}}"
        end
    end
end
