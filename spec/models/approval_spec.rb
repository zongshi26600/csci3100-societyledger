require "rails_helper"

RSpec.describe "Expense approval" do
  include_context "a society ledger"

  it "refuses an expense above the remaining budget without writing anything" do
    claim = expense(member, cents: 10_001)
    expect { claim.approve!(officer) }.to raise_error(Claim::RuleError, /exceeds/)
    expect(claim.reload.status).to eq("submitted")
    expect(society.reload.balance_cents).to eq(10_000)
    expect(claim.budget_entry).to be_nil
  end
end
