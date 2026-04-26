FactoryBot.define do
  factory :chunk do
    document
    sequence(:position) { |n| n }
    content { "This is a sample chunk of text that contains useful information about a specific topic." }
    term_vector { { "sample" => 0.5, "chunk" => 0.3 } }
    embedding { Array.new(Vectorizer::EMBEDDING_DIM, 0.0).tap { |a| a[0] = 1.0 } }
  end
end
