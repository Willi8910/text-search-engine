require "rails_helper"

RSpec.describe AnswerBuilder do
  let(:doc) { create(:document, title: "AI Overview") }
  let(:chunk1) do
    create(:chunk, document: doc, position: 0,
      content: "Machine learning enables computers to learn from data. It is a core part of artificial intelligence.")
  end
  let(:chunk2) do
    create(:chunk, document: doc, position: 1,
      content: "Neural networks are computational models inspired by biological neurons in the human brain.")
  end

  describe "#call" do
    subject { described_class.new(query, [ chunk1, chunk2 ]).call }

    let(:query) { "machine learning computers" }

    it "returns a hash with answer and sources" do
      expect(subject.keys).to contain_exactly(:answer, :sources)
    end

    it "returns a non-empty answer" do
      expect(subject[:answer]).not_to be_blank
    end

    it "includes sentences relevant to the query" do
      expect(subject[:answer].downcase).to include("machine learning").or include("computers").or include("learn")
    end

    it "builds sources with title, chunk_position, and full content" do
      source = subject[:sources].first
      expect(source[:title]).to eq("AI Overview")
      expect(source[:chunk_position]).to be_a(Integer)
      expect(source[:content]).to be_a(String)
      expect(source[:content]).to eq(chunk1.content)
    end

    it "deduplicates sources" do
      result = described_class.new(query, [ chunk1, chunk1 ]).call
      expect(result[:sources].uniq { |s| [ s[:title], s[:chunk_position] ] }).to eq(result[:sources])
    end

    context "with no chunks" do
      it "returns a not found message" do
        result = described_class.new("anything", []).call
        expect(result[:answer]).to include("No relevant content")
        expect(result[:sources]).to be_empty
      end
    end
  end
end
