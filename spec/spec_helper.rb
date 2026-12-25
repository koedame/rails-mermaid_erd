ENV["RAILS_ENV"] ||= "test"

require "simplecov"
SimpleCov.start do
  enable_coverage :branch
  specs = %r{^/spec/}
  respond_to?(:skip) ? skip(specs) : add_filter(specs)
end

require File.expand_path("./dummy/config/environment", __dir__)
require "rspec/rails"
require_relative "support/headless_browser"

RSpec.configure do |config|
  # If you"re not using ActiveRecord, or you"d prefer not to run each of your
  # examples within a transaction, remove the following line or assign false
  # instead of true.
  config.use_transactional_fixtures = true

  # If true, the base class of anonymous controllers will be inferred
  # automatically. This will be the default behavior in future versions of
  # rspec-rails.
  config.infer_base_class_for_anonymous_controllers = false
end
