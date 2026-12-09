require "rails_helper"

RSpec.describe "Private claim requests", type: :request do
  include_context "a society ledger"
  let(:other) { Society.create!(name: "Other society", balance_cents: 50_000) }
  let(:external) { enroll(other, "officer", "external") }
  def login(membership)
    post login_path, params: { email: membership.user.email, password: "sample-pass" }
    expect(response).to redirect_to(root_path)
  end

  it "requires sign-in and handles invalid credentials" do
    get receipt_claim_path(expense(member))
    expect(response).to redirect_to(login_path)
    post login_path, params: { email: member.user.email, password: "wrong" }
    expect(response).to have_http_status(422)
  end

  it "scopes lists, private receipts and review actions to the active society" do
    hidden = expense(external)
    visible = expense(member)
    login(officer)
    get root_path
    expect(response.body).to include(claim_path(visible))
    expect(response.body).not_to include(%(href="#{claim_path(hidden)}"))
    get claim_path(hidden)
    expect(response).to have_http_status(:not_found)
    get receipt_claim_path(hidden)
    expect(response).to have_http_status(:not_found)
    post approve_claim_path(hidden)
    expect(response).to have_http_status(:not_found)
    patch workspace_path, params: { membership_id: external.id }
    expect(response).to have_http_status(:not_found)
    expect(hidden.reload.status).to eq("submitted")
    expect(other.reload.balance_cents).to eq(50_000)
  end

  it "limits a member to personal records and ignores submitted privilege fields" do
    private_claim = expense(officer)
    login(member)
    get receipt_claim_path(private_claim)
    expect(response).to have_http_status(:not_found)
    post claims_path, params: { claim: { description: "Canvas", receipt_key: "supplies", amount: "14.99",
                                          status: "approved", membership_id: officer.id, amount_cents: 1 } }
    claim = member.claims.find_by!(description: "Canvas")
    expect(claim).to have_attributes(status: "submitted", amount_cents: 1499)
    post approve_claim_path(claim)
    expect(response).to have_http_status(:forbidden)
    get receipt_claim_path(claim)
    expect(response.body).to include("Canvas", "Fictional sample receipt")
  end

  it "switches a shared account to its own different role" do
    lower = other.memberships.create!(user: officer.user, role: "member")
    foreign_claim = expense(external)
    login(officer)
    patch workspace_path, params: { membership_id: lower.id }
    get root_path
    expect(response.body).to include("Other society", "My claims")
    expect(response.body).not_to include("Available budget")
    post approve_claim_path(foreign_claim)
    expect(response).to have_http_status(:not_found)
    delete logout_path
    get root_path
    expect(response).to redirect_to(login_path)
  end

  it "combines case-insensitive search with status and treats wildcards literally" do
    hit = expense(member)
    hit.update!(description: "100% Paper")
    expense(member).update!(description: "Paper clips")
    withdrawn = expense(member)
    withdrawn.update!(description: "Paper bags")
    withdrawn.reject!(officer, "Wrong quantity")
    login(officer)
    get claims_path, params: { q: "PAPER", status: "rejected" }
    expect(response.body).to include("Paper bags")
    expect(response.body).not_to include("100% Paper", "Paper clips")
    get claims_path, params: { q: "%" }
    expect(response.body).to include("100% Paper")
    expect(response.body).not_to include("Paper bags", "Paper clips")
  end

  it "returns form errors without creating a claim or changing a rejection" do
    login(member)
    expect {
      post claims_path, params: { claim: { description: "   ", receipt_key: "unknown", amount: "0" } }
    }.not_to change(Claim, :count)
    expect(response).to have_http_status(422)
    claim = expense(member)
    claim.reject!(officer, "Change amount")
    patch claim_path(claim), params: { claim: { amount: "1.234" } }
    expect(response).to have_http_status(422)
    expect(claim.reload).to have_attributes(status: "rejected", amount_cents: 1234)
  end

  it "denies direct edits to approved claims and renders budget failures clearly" do
    claim = expense(member, cents: 11_000)
    login(officer)
    post approve_claim_path(claim)
    expect(response).to have_http_status(422)
    expect(response.body).to include("exceeds the available budget")
    claim.update!(amount_cents: 99)
    claim.approve!(officer)
    get edit_claim_path(claim)
    expect(response).to have_http_status(:forbidden)
    login(member)
    patch claim_path(claim), params: { claim: { amount: "5.00" } }
    expect(response).to have_http_status(422)
    expect(claim.reload.amount_cents).to eq(99)
  end
end
