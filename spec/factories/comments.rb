FactoryBot.define do
  factory :comment do
    event
    member
    sequence(:body) { |n| "コメント#{n}" }
  end
end
