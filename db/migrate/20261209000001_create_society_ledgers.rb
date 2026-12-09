class CreateSocietyLedgers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :email, null: false, index: { unique: true }
      t.string :name, null: false
      t.string :password_digest, null: false
      t.timestamps
    end
    create_table :societies do |t|
      t.string :name, null: false, index: { unique: true }
      t.bigint :balance_cents, null: false
      t.check_constraint "balance_cents >= 0", name: "nonnegative_balance"
      t.timestamps
    end
    create_table :memberships do |t|
      t.references :user, foreign_key: true, null: false
      t.references :society, foreign_key: true, null: false
      t.string :role, null: false
      t.check_constraint "role IN ('member', 'officer')", name: "valid_role"
      t.index %i[society_id user_id], unique: true
      t.timestamps
    end
    create_table :claims do |t|
      t.references :membership, foreign_key: true, null: false
      t.string :description, null: false, limit: 160
      t.bigint :amount_cents, null: false
      t.string :receipt_key, null: false
      t.string :status, null: false, default: "submitted"
      t.string :rejection_reason, limit: 300
      t.references :reviewer, foreign_key: { to_table: :memberships }
      t.check_constraint "amount_cents > 0", name: "positive_expense"
      t.check_constraint "status IN ('submitted', 'approved', 'rejected', 'revised')", name: "valid_claim_state"
      t.timestamps
    end
    create_table :budget_entries do |t|
      t.references :claim, null: false, foreign_key: true, index: { unique: true }
      t.bigint :amount_cents, null: false
      t.check_constraint "amount_cents > 0", name: "positive_debit"
      t.timestamps
    end
  end
end
