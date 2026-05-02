require_relative "spec_helper"

ENV["RAILS_ENV"] ||= "test"
require File.expand_path("../config/environment", __dir__)
abort("Rails is in production!") if Rails.env.production?
require "rspec/rails"
require_relative "support/vcr"

ActiveRecord::Migration.maintain_test_schema!

RSpec.configure do |config|
  config.use_transactional_fixtures = true
  config.infer_spec_type_from_file_location!
  config.fixture_paths = [File.expand_path("fixtures", __dir__)]
end
