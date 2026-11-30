class CreateExpenseClaimModels < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :name, null: false
      t.string :email, null: false
      t.timestamps
    end
    add_index :users, :email, unique: true

    create_table :societies do |t|
      t.string :name, null: false
      t.integer :remaining_budget_cents, null: false, default: 0
      t.timestamps
      t.check_constraint "remaining_budget_cents >= 0", name: "societies_nonnegative_budget"
    end

    create_table :memberships do |t|
      t.references :user, null: false, foreign_key: true
      t.references :society, null: false, foreign_key: true
      t.string :role, null: false, default: "member"
      t.timestamps
      t.check_constraint "role IN ('member', 'officer')", name: "memberships_valid_role"
    end
    add_index :memberships, [ :user_id, :society_id ], unique: true

    create_table :expense_claims do |t|
      t.references :society, null: false, foreign_key: true
      t.references :submitter, null: false, foreign_key: { to_table: :memberships }
      t.references :reviewer, foreign_key: { to_table: :memberships }
      t.references :original_claim, foreign_key: { to_table: :expense_claims }
      t.text :description, null: false
      t.integer :amount_cents, null: false
      t.string :status, null: false, default: "submitted"
      t.text :review_note
      t.datetime :reviewed_at
      t.timestamps
      t.check_constraint "amount_cents > 0", name: "expense_claims_positive_amount"
      t.check_constraint "status IN ('submitted', 'revision_requested', 'rejected', 'approved')",
        name: "expense_claims_valid_status"
    end
    add_index :expense_claims, [ :society_id, :status ]
  end
end
