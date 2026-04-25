FactoryBot.define do
  factory :document do
    sequence(:title) { |n| "Document #{n}" }
    raw_content { "This is sample raw content for the document. It contains several sentences about various topics." }
  end
end
