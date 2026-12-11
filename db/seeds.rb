require_relative "migrate/20261210000000_create_demo_root_account"
require_relative "demo_data"

CreateDemoRootAccount.new.up
DemoData.load!
