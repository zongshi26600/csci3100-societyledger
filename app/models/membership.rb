class Membership < ApplicationRecord
  belongs_to :society
  belongs_to :user
  has_many :claims
  validates :role, inclusion: { in: %w[officer member] }

  def officer?
    role == "officer"
  end

  def visible_claims
    officer? ? society.claims : claims
  end
end
