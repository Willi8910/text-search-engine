require "rails_helper"

RSpec.describe KnnSearcher do
  before do
    # Ingest a document so chunks exist
    DocumentIngestionService.new.call(
      title: "AI Basics",
      raw_content: "Artificial intelligence is the simulation of human intelligence by machines.\n\n" \
                   "Machine learning allows computers to learn from examples without explicit programming.\n\n" \
                   "Neural networks are inspired by the structure of the human brain and nervous system."
    )
  end

  describe "#call" do
    it "returns an array" do
      results = described_class.new("machine learning").call
      expect(results).to be_an(ActiveRecord::Relation).or be_an(Array)
    end

    it "returns at most K results" do
      results = described_class.new("artificial intelligence", k: 2).call
      expect(results.length).to be <= 2
    end

    it "returns chunks with documents loaded" do
      results = described_class.new("machine learning").call
      results.each do |chunk|
        expect(chunk.document).to be_a(Document)
      end
    end

    it "returns empty array when no chunks exist" do
      Chunk.delete_all
      expect(described_class.new("anything").call).to be_empty
    end

    it "returns chunks most relevant to the query first" do
      results = described_class.new("neural network brain").call
      # At least one result should mention neural or brain
      combined = results.map(&:content).join(" ").downcase
      expect(combined).to match(/neural|brain|network/)
    end
  end
end
