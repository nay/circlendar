class Member < Player
  has_many :comments, dependent: :destroy

  validates :user, presence: true
end
