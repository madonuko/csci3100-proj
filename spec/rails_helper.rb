require "spec_helper"

ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
abort("Cannot run specs in production") if Rails.env.production?

require "rspec/rails"
require_relative "support/authentication_helpers"

ActiveRecord::Migration.maintain_test_schema!

RSpec.configure do |config|
  config.use_transactional_fixtures = true
  config.filter_rails_from_backtrace!
  config.include AuthenticationHelpers, type: :request
end
