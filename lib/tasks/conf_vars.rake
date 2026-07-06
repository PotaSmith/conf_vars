# frozen_string_literal: true

# local_configのサンプルを作る
# rake conf_vars:generate_sample

require "fileutils"
require_relative "../conf_vars/sample_generator"

namespace :conf_vars do
    desc "Generate conf_vars.sample for a specific file. Usage: rake conf_vars:generate_sample FILE=filename.rb"
    task :generate_sample do
        file_name = ENV["FILE"] or abort "Usage: rake conf_vars:generate_sample FILE=filename.rb"
        source_path = Rails.root.join("config/conf_vars", file_name)
        abort "File not found: #{source_path}" unless File.exist?(source_path)

        sample_dir = Rails.root.join("config/conf_vars.sample")
        FileUtils.mkdir_p(sample_dir)

        sample_path = sample_dir.join(file_name)
        FileUtils.rm_f(sample_path)

        ConfVars::SampleGenerator.generate_sample_file(source_path, sample_path)
    end

    desc "Generate conf_vars.sample for all files in conf_vars"
    task :generate_sample_all do
        sample_dir = Rails.root.join("config/conf_vars.sample")
        FileUtils.mkdir_p(sample_dir)

        source_files = Dir[Rails.root.join("config/conf_vars/*.rb")].map { |f| File.basename(f) }

        source_files.each do |file_name|
            source_path = Rails.root.join("config/conf_vars", file_name)
            sample_path = sample_dir.join(file_name)
            FileUtils.rm_f(sample_path)
            ConfVars::SampleGenerator.generate_sample_file(source_path, sample_path)
        end

        orphaned = Dir[sample_dir.join("*.rb")].map { |f| File.basename(f) } - source_files
        if orphaned.any?
            puts "\nOrphaned sample files (no corresponding source):"
            orphaned.each { |f| puts "  #{f}" }
        end
    end
end
