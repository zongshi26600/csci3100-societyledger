ENV["RAILS_ENV"] ||= "test"
require_relative "../test_support/coverage"
require_relative "../config/environment"
abort "Tests require the test environment" unless Rails.env.test?
require "rspec/rails"
require_relative "support/ledger"

RSpec.configure do |config|
  config.infer_spec_type_from_file_location!
  config.use_transactional_fixtures = true
end
