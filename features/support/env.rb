ENV["RAILS_ENV"] ||= "test"
require_relative "../../test_support/coverage"
require_relative "../../config/environment"
abort "Acceptance tests require the test environment" unless Rails.env.test?
require "capybara/dsl"
require "rspec/expectations"
Capybara.app = Rails.application
Capybara.default_driver = :rack_test
World(Capybara::DSL, RSpec::Matchers)

Around do |_, scenario|
  ApplicationRecord.transaction do
    scenario.call
    raise ActiveRecord::Rollback
  end
ensure
  Capybara.reset_sessions!
end
