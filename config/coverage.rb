require "simplecov"

module ProjectCoverage
  def self.configure
    SimpleCov.root(File.expand_path("..", __dir__))
    SimpleCov.enable_coverage :branch
    SimpleCov.track_files "app/**/*.rb"
    SimpleCov.add_filter do |source_file|
      !source_file.filename.start_with?("#{SimpleCov.root}/app/")
    end
    %w[controllers models helpers mailers jobs channels].each do |directory|
      SimpleCov.add_group directory.capitalize, "app/#{directory}"
    end
  end
end

if ENV["COVERAGE"] == "1"
  SimpleCov.start do
    ProjectCoverage.configure
    command_name ENV.fetch("COVERAGE_SUITE", "RSpec")
    coverage_dir "coverage/#{ENV.fetch('COVERAGE_SUITE', 'RSpec').downcase}"
  end
end
