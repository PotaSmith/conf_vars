# frozen_string_literal: true

RSpec.describe ConfVars do
    it "has a version number" do
        expect(ConfVars::VERSION).not_to be nil
    end

    describe ".setup!" do
        it "creates a loader instance" do
            root_path = Dir.mktmpdir

            begin
                FileUtils.mkdir_p(File.join(root_path, "config", "conf_vars"))
                File.write(File.join(root_path, ".gitignore"), "/config/conf_vars/\n")
                File.write(
                    File.join(root_path, "config", "conf_vars", "app.rb"),
                    <<~RUBY,
                        development: {
                            name: "test-app",
                        },
                    RUBY
                )

                described_class.setup!(root_path)

                expect(described_class.get(:app, :name)).to eq("test-app")
            ensure
                FileUtils.rm_rf(root_path)
                described_class.remove_instance_variable(:@instance) if described_class.instance_variable_defined?(:@instance)
            end
        end
    end
end
