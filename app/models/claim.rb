class Claim < ApplicationRecord
  class RuleError < StandardError; end
  class PermissionError < StandardError; end

  STATES = %w[submitted approved rejected revised].freeze
  RECEIPTS = {
    "print" => ["Print studio", "Flyers, signs and paper goods"],
    "supplies" => ["Supply counter", "Workshop tools and materials"],
    "travel" => ["Transit desk", "Local travel for society activities"]
  }.freeze

  belongs_to :membership
  belongs_to :reviewer, class_name: "Membership", optional: true
  has_one :budget_entry
  normalizes :description, with: ->(value) { value.strip }
  validates :description, presence: true, length: { maximum: 160 }
  validates :amount_cents, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 99_999_999 }
  validates :receipt_key, inclusion: { in: RECEIPTS.keys, message: "must be a sample from the receipt library" }
  validates :status, inclusion: { in: STATES }

  def amount
    @entered_amount || (format("%.2f", BigDecimal(amount_cents.to_s) / 100) if amount_cents)
  end

  def amount=(text)
    @entered_amount = text.to_s.strip
    self.amount_cents = if /\A\d{1,6}(?:\.\d{1,2})?\z/.match?(@entered_amount)
      (BigDecimal(@entered_amount) * 100).to_i
    end
  end

  def approve!(actor)
    check_officer!(actor)
    raise RuleError, "You cannot approve your own claim." if actor == membership
    society = membership.society
    society.with_lock do
      lock!
      require_state!("submitted")
      raise RuleError, "This claim exceeds the available budget." if amount_cents > society.balance_cents
      society.update!(balance_cents: society.balance_cents - amount_cents)
      create_budget_entry!(amount_cents: amount_cents)
      update!(status: "approved", reviewer: actor)
    end
  end

  def reject!(actor, reason)
    check_officer!(actor)
    with_lock do
      require_state!("submitted")
      reason = reason.to_s.strip
      raise RuleError, "Enter a rejection reason of 1 to 300 characters." unless (1..300).cover?(reason.length)
      update!(status: "rejected", rejection_reason: reason, reviewer: actor)
    end
  end

  def revise!(actor, attributes)
    check_owner!(actor)
    with_lock do
      require_state!("rejected")
      update!(attributes.merge(status: "revised"))
    end
  end

  def resubmit!(actor)
    check_owner!(actor)
    with_lock do
      require_state!("revised")
      update!(status: "submitted", rejection_reason: nil, reviewer: nil)
    end
  end

  private

  def check_officer!(actor)
    raise PermissionError unless actor.officer? && actor.society_id == membership.society_id
  end

  def check_owner!(actor)
    raise PermissionError unless actor == membership
  end

  def require_state!(expected)
    raise RuleError, "This action requires a #{expected} claim." unless status == expected
  end
end
