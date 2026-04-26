require "rails_helper"

RSpec.describe Vectorizer do
  let(:content) { "the quick brown fox jumps over the lazy dog" }
  let(:result) { described_class.new(content).call }

  describe "#call" do
    it "returns a Result struct" do
      expect(result).to be_a(Vectorizer::Result)
    end

    it "removes stop words from term_weights" do
      expect(result.term_weights.keys).not_to include("the", "over")
    end

    it "includes content words in term_weights" do
      # After stemming: "jumps" -> "jump"
      expect(result.term_weights.keys).to include("quick", "brown", "fox", "jump", "lazy", "dog")
    end

    it "produces non-negative TF-IDF scores" do
      result.term_weights.each_value do |score|
        expect(score).to be >= 0
      end
    end

    it "produces an embedding array of size EMBEDDING_DIM" do
      expect(result.embedding_array.length).to eq(Vectorizer::EMBEDDING_DIM)
    end

    it "produces a normalized embedding (unit vector)" do
      mag = Math.sqrt(result.embedding_array.sum { |v| v * v })
      expect(mag).to be_within(0.001).of(1.0)
    end

    it "produces a zero embedding for empty content" do
      r = described_class.new("").call
      expect(r.embedding_array.all?(&:zero?)).to be(true)
    end
  end

  ChunkStub = Struct.new(:content)

  describe ".compute_corpus_idf" do
    let(:chunks) do
      [
        ChunkStub.new("machine learning algorithms process data"),
        ChunkStub.new("deep learning neural networks train data"),
        ChunkStub.new("data science statistics analysis")
      ]
    end

    it "returns a hash of IDF weights" do
      idf = described_class.compute_corpus_idf(chunks)
      expect(idf).to be_a(Hash)
    end

    it "assigns lower IDF to more common terms" do
      idf = described_class.compute_corpus_idf(chunks)
      # "data" appears in all 3 chunks; "machine" appears in 1
      expect(idf["data"]).to be < idf["machine"]
    end
  end

  describe ".build_vocabulary" do
    let(:chunks) do
      [
        ChunkStub.new("machine learning algorithms"),
        ChunkStub.new("deep learning networks")
      ]
    end

    it "returns a sorted array of unique non-stop tokens" do
      vocab = described_class.build_vocabulary(chunks)
      expect(vocab).to be_a(Array)
      expect(vocab).to eq(vocab.sort)
      # After stemming: "learning" -> "learn", "algorithms" -> "algorithm", "networks" -> "network"
      expect(vocab).to include("machine", "learn", "deep")
    end
  end
end
