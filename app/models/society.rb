class Society < ApplicationRecord
  has_many :memberships
  has_many :claims, through: :memberships
  validates :balance_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end
