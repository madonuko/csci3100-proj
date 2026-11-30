class AddOptimisticLockingToExpenseModels < ActiveRecord::Migration[8.1]
  def change
    # Prevent stale instances from overwriting budgets, revoked roles, or
    # claims that have since been approved.
    add_column :societies, :lock_version, :integer, null: false, default: 0
    add_column :memberships, :lock_version, :integer, null: false, default: 0
    add_column :expense_claims, :lock_version, :integer, null: false, default: 0
  end
end
