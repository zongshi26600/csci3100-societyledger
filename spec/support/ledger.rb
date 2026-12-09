RSpec.shared_context "a society ledger" do
  let(:society) { Society.create!(name: "Test Fern", balance_cents: 10_000) }
  let(:member) { enroll(society, "member", "m") }
  let(:officer) { enroll(society, "officer", "o") }

  def enroll(group, role, alias_name)
    user = User.create!(name: alias_name, email: "#{alias_name}@example.test", password: "sample-pass")
    group.memberships.create!(user: user, role: role)
  end

  def expense(owner, cents: 1_234)
    owner.claims.create!(description: "Studio materials", amount_cents: cents, receipt_key: "print")
  end
end
