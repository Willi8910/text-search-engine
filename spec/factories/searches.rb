FactoryBot.define do
  factory :search do
    sequence(:query) { |n| "What is topic #{n}?" }
    answer  { "This is the answer to the question." }
    sources { [ { "title" => "Doc", "chunk_position" => 0, "content" => "Some chunk text." } ] }
  end
end
