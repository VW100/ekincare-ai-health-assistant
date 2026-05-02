RSpec.configure do |config|
  config.expect_with(:rspec) { |e| e.syntax = :expect }
  config.example_status_persistence_file_path = ".rspec_status"
  config.order = :random
  Kernel.srand(config.seed)
end
