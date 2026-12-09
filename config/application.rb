require_relative "boot"
require "rails"
require "active_model/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_view/railtie"
require "active_support/core_ext/numeric/time"

module SocietyLedger
  class Application < Rails::Application
    config.load_defaults 8.1
    config.time_zone = "Hong Kong"
    config.session_store :cookie_store, key: "_society_ledger", same_site: :lax, expire_after: 8.hours
    config.filter_parameters += %i[password password_confirmation]
    config.generators.system_tests = nil
  end
end
