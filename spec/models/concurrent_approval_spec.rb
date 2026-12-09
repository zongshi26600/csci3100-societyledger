require "rails_helper"
require "timeout"

RSpec.describe "Concurrent PostgreSQL approvals" do
  self.use_transactional_tests = false
  include_context "a society ledger"

  after do
    # Clean only records created by this group, even when a worker failed.
    owners = society.memberships.pluck(:user_id)
    claims = society.claims.pluck(:id)
    BudgetEntry.where(claim_id: claims).delete_all
    Claim.where(id: claims).delete_all
    Membership.where(society: society).delete_all
    User.where(id: owners).delete_all
    society.destroy!
  end

  def race(claims, reviewer)
    ready = Queue.new
    go = Queue.new
    workers = claims.map do |claim|
      Thread.new do
        ApplicationRecord.connection_pool.with_connection do
          candidate = Claim.find(claim.id)
          actor = Membership.find(reviewer.id)
          ready << true
          go.pop
          candidate.approve!(actor)
          :approved
        rescue Claim::RuleError
          :denied
        end
      end
    end
    Timeout.timeout(15) do
      workers.size.times { ready.pop }
      workers.size.times { go << true }
      workers.map(&:value)
    end
  ensure
    workers&.each { |worker| worker.kill if worker.alive? }
  end

  it "serializes duplicate requests for one expense" do
    claim = expense(member, cents: 6_000)
    expect(race([claim, claim], officer)).to contain_exactly(:approved, :denied)
    expect(BudgetEntry.where(claim: claim).count).to eq(1)
    expect(society.reload.balance_cents).to eq(4_000)
  end

  it "allows only one of two expenses that are jointly unaffordable" do
    claims = Array.new(2) { expense(member, cents: 6_000) }
    expect(race(claims, officer)).to contain_exactly(:approved, :denied)
    expect(claims.map { |claim| claim.reload.status }).to contain_exactly("approved", "submitted")
    expect(BudgetEntry.where(claim: claims).sum(:amount_cents)).to eq(6_000)
    expect(society.reload.balance_cents).to eq(4_000)
  end
end
