class User < ApplicationRecord
  has_secure_password

  has_many :sessions, dependent: :destroy
  has_many :memberships, dependent: :restrict_with_error
  has_many :societies, through: :memberships

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :name, presence: true
  validates :password, length: { minimum: 12 }, allow_nil: true
  validates :email, presence: true, uniqueness: true,
    format: { with: URI::MailTo::EMAIL_REGEXP }
end
