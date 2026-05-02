require "vcr"
require "webmock/rspec"

VCR.configure do |c|
  c.cassette_library_dir = File.expand_path("../cassettes", __dir__)
  c.hook_into :webmock
  c.configure_rspec_metadata!
  c.default_cassette_options = { record: :new_episodes, allow_playback_repeats: true }

  # Hide the API key in recorded cassettes.
  c.filter_sensitive_data("<GEMINI_API_KEY>") { ENV["GEMINI_API_KEY"] }
end

WebMock.disable_net_connect!(allow_localhost: true)
