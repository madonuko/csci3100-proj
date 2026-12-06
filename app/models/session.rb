class Session < ApplicationRecord
  belongs_to :user

  scope :active, -> { where(created_at: 2.weeks.ago..) }
end
