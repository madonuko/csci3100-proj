Rake::Task["db:migrate"].enhance do
  require_relative "../../db/migrate/20261210000000_create_demo_root_account"
  CreateDemoRootAccount.new.up
end
