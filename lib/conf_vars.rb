# frozen_string_literal: true

require "pathname"
require "yaml"

require_relative "conf_vars/version"
require_relative "conf_vars/loader"
require_relative "conf_vars/railtie" if defined?(Rails::Railtie)

module ConfVars
    class Error < StandardError; end

    None = Object.new.freeze

    def self.setup!(root_path = nil)
        @instance = Loader.new(root_path)
    end

    def self.instance
        @instance || raise(Error, "ConfVars.setup! が呼ばれていません")
    end

    def self.[](key)                                   = instance[key]
    def self.get(key, *path)                           = instance.get(key, *path)
    def self.get_to_yaml(key, *path)                   = instance.get_to_yaml(key, *path)
    def self.apply(method_name, target, key, *path)    = instance.apply(method_name, target, key, *path)
end
