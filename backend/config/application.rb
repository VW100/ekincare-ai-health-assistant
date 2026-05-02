require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_view/railtie"

Bundler.require(*Rails.groups)

module EkincareApi
  class Application < Rails::Application
    config.load_defaults 7.1
    config.api_only = true
    config.autoload_lib(ignore: %w[assets tasks])
    config.time_zone = "UTC"
    config.active_record.default_timezone = :utc

    # Background jobs run in-process via thread pool. Swap to :solid_queue
    # or :sidekiq when you have Redis/Postgres available.
    config.active_job.queue_adapter = :async

    # Don't log raw health values — privacy by design
    config.filter_parameters += [
      :value, :observations, :report, :raw, :health_data, :marker_value
    ]
  end
end
