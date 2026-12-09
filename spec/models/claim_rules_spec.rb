require "rails_helper"

RSpec.describe Claim do
  include_context "a society ledger"

  it "records exactly one debit and allows approval at the exact balance" do
    claim = expense(member, cents: 10_000)
    claim.approve!(officer)
    expect { claim.approve!(officer) }.to raise_error(Claim::RuleError)
    expect(claim.reload).to have_attributes(status: "approved", reviewer: officer)
    expect(claim.budget_entry.amount_cents).to eq(10_000)
    expect(society.reload.balance_cents).to eq(0)
  end

  it "denies self approval, member review, and external officers" do
    claim = expense(officer)
    outsider = enroll(Society.create!(name: "Orbit", balance_cents: 1), "officer", "outsider")
    expect { claim.approve!(officer) }.to raise_error(Claim::RuleError, /own claim/)
    expect { claim.approve!(member) }.to raise_error(Claim::PermissionError)
    expect { claim.reject!(outsider, "Foreign review") }.to raise_error(Claim::PermissionError)
    expect(society.reload.balance_cents).to eq(10_000)
    expect(claim.reload.budget_entry).to be_nil
  end

  it "rolls back the debit if recording the approval fails" do
    claim = expense(member)
    allow(claim).to receive(:create_budget_entry!).and_raise(ActiveRecord::RecordNotUnique)
    expect { claim.approve!(officer) }.to raise_error(ActiveRecord::RecordNotUnique)
    expect(claim.reload.status).to eq("submitted")
    expect(society.reload.balance_cents).to eq(10_000)
  end

  it "validates the reason and permits only the owner to revise and resubmit" do
    claim = expense(member)
    expect { claim.reject!(officer, " ") }.to raise_error(Claim::RuleError, /reason/)
    expect { claim.resubmit!(member) }.to raise_error(Claim::RuleError)
    claim.reject!(officer, "Check total")
    expect { claim.revise!(officer, amount: "1") }.to raise_error(Claim::PermissionError)
    claim.revise!(member, amount: "1.25")
    expect(claim.reload).to have_attributes(status: "revised", amount_cents: 125)
    expect { claim.approve!(officer) }.to raise_error(Claim::RuleError)
    expect { claim.resubmit!(officer) }.to raise_error(Claim::PermissionError)
    claim.resubmit!(member)
    expect(claim.reload).to have_attributes(status: "submitted", rejection_reason: nil, reviewer: nil)
    expect(society.reload.balance_cents).to eq(10_000)
  end

  it "makes approved claims final" do
    claim = expense(member)
    claim.approve!(officer)
    expect { claim.reject!(officer, "Reopen") }.to raise_error(Claim::RuleError)
    expect { claim.revise!(member, amount: "1.00") }.to raise_error(Claim::RuleError)
    expect { claim.resubmit!(member) }.to raise_error(Claim::RuleError)
    expect(claim.reload.amount_cents).to eq(1_234)
  end

  it "validates the decimal amount, description, and sample receipt" do
    claim = member.claims.build
    [nil, "0", "-1", "abc", "1.234", "1e2", "1000000"].each do |value|
      claim.amount = value
      expect(claim).not_to be_valid
      expect(claim.errors[:amount_cents]).to be_present
    end
    expect(claim.errors[:description]).to be_present
    expect(claim.errors[:receipt_key]).to be_present
    claim.assign_attributes(description: " String ", receipt_key: "travel", amount: "0.01")
    expect(claim).to be_valid
    expect(claim).to have_attributes(amount_cents: 1, description: "String")
  end
end
