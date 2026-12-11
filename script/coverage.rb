ENV["COVERAGE"] = "0"
require_relative "../config/coverage"

%w[RSpec Cucumber].each do |suite|
  executable = suite == "RSpec" ? "rspec" : "cucumber"
  success = system(
    { "RAILS_ENV" => "test", "CI" => "1", "COVERAGE" => "1", "COVERAGE_SUITE" => suite },
    "bundle", "exec", executable
  )
  abort "#{suite} failed; combined coverage was not generated." unless success
end

SimpleCov.collate(%w[coverage/rspec/.resultset.json coverage/cucumber/.resultset.json]) do
  ProjectCoverage.configure
  coverage_dir "coverage"
  minimum_coverage line: 80
end

summary = SimpleCov.result.coverage_statistics.transform_values do |statistics|
  { covered: statistics.covered, total: statistics.total, percent: statistics.percent.round(2) }
end
File.write("coverage/summary.json", JSON.pretty_generate(summary))
