require "rails_helper"

RSpec.describe Chunker do
  describe "#call" do
    context "with paragraph-separated text" do
      let(:text) do
        "First paragraph with enough content to meet the minimum length requirement here.\n\n" \
        "Second paragraph also has enough content so it passes the minimum length filter.\n\n" \
        "Third paragraph contains additional information about the topic being discussed."
      end

      it "splits into paragraphs" do
        chunks = described_class.new(text).call
        expect(chunks.length).to eq(3)
      end

      it "assigns sequential positions" do
        chunks = described_class.new(text).call
        expect(chunks.map { |c| c[:position] }).to eq([ 0, 1, 2 ])
      end

      it "adds overlap from next paragraph to each chunk" do
        chunks = described_class.new(text).call
        expect(chunks.first[:content]).to include("Second")
      end
    end

    context "with single-paragraph text (window fallback)" do
      let(:text) { "a" * 1000 }

      it "falls back to fixed-window splitting" do
        chunks = described_class.new(text).call
        expect(chunks.length).to be > 1
      end

      it "each window is at most WINDOW_SIZE characters" do
        chunks = described_class.new(text).call
        chunks.each do |chunk|
          expect(chunk[:content].length).to be <= Chunker::WINDOW_SIZE
        end
      end
    end

    context "with short content" do
      it "filters out chunks shorter than MIN_LENGTH" do
        text = "Short.\n\nAlso short.\n\nThis one is long enough to meet the minimum length requirement for chunks."
        chunks = described_class.new(text).call
        chunks.each do |chunk|
          expect(chunk[:content].length).to be >= Chunker::MIN_LENGTH
        end
      end
    end

    context "with empty text" do
      it "returns an empty array" do
        expect(described_class.new("").call).to eq([])
      end
    end
  end
end
