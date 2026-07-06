# frozen_string_literal: true

module ConfVars
    class Railtie < Rails::Railtie
        config.before_configuration do
            ConfVars.setup!
        end

        rake_tasks do
            load File.expand_path("../tasks/conf_vars.rake", __dir__)
        end
    end
end
