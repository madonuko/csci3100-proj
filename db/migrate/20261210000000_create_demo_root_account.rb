require "bcrypt"

class CreateDemoRootAccount < ActiveRecord::Migration[8.1]
  class DemoAccount < ActiveRecord::Base
    self.table_name = "users"
  end

  def up
    DemoAccount.find_or_create_by!(email: "root@example.com") do |account|
      account.name = "root"
      account.password_digest = BCrypt::Password.create("root")
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "The demo account must not be deleted automatically"
  end
end
