class User < ApplicationRecord
  has_secure_password
  has_many :memberships
  normalizes :email, with: ->(email) { email.strip.downcase }
  validates :email, :name, presence: true
  validates :email, uniqueness: true
end
