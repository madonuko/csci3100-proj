ENV["RAILS_ENV"] ||= "test"
ENV["CR_REMOVE_RACK_TEST_HELPERS"] = "true"

require_relative "../../config/coverage" if ENV["COVERAGE"] == "1"
require_relative "../../config/environment"
abort("Acceptance tests must run in the test environment") unless Rails.env.test?

require "cucumber/rails"
require "rspec/expectations"
require "database_cleaner/active_record"
require_relative "../../db/demo_data"

World(RSpec::Matchers)
World(Rails.application.routes.url_helpers)

Capybara.default_driver = :rack_test
ActionController::Base.allow_forgery_protection = true
Cucumber::Rails::Database.autorun_database_cleaner = false
DatabaseCleaner[:active_record].strategy = :transaction

Around do |_scenario, run_scenario|
  DatabaseCleaner[:active_record].cleaning(&run_scenario)
end
