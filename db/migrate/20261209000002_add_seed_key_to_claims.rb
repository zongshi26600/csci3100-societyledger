class AddSeedKeyToClaims < ActiveRecord::Migration[8.1]
  def change
    add_column :claims, :seed_key, :string
    add_index :claims, :seed_key, unique: true
  end
end
