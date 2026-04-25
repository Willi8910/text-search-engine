require "rails_helper"

RSpec.describe DocumentIngestionService do
  describe "#call" do
    let(:title) { "Test Document" }
    let(:raw_content) do
      "Machine learning is a branch of artificial intelligence. It enables systems to learn from data.\n\n" \
      "Deep learning uses neural networks with many layers. These networks can recognize patterns in data.\n\n" \
      "Natural language processing helps computers understand human language. It powers chatbots and translators."
    end

    it "creates a document" do
      expect { described_class.new.call(title: title, raw_content: raw_content) }
        .to change(Document, :count).by(1)
    end

    it "creates chunks for the document" do
      expect { described_class.new.call(title: title, raw_content: raw_content) }
        .to change(Chunk, :count).by_at_least(1)
    end

    it "returns the created document" do
      doc = described_class.new.call(title: title, raw_content: raw_content)
      expect(doc).to be_a(Document)
      expect(doc.title).to eq(title)
    end

    it "stores term_vector on each chunk" do
      doc = described_class.new.call(title: title, raw_content: raw_content)
      doc.chunks.each do |chunk|
        expect(chunk.term_vector).to be_a(Hash)
        expect(chunk.term_vector).not_to be_empty
      end
    end

    it "stores embedding on each chunk" do
      doc = described_class.new.call(title: title, raw_content: raw_content)
      doc.chunks.each do |chunk|
        expect(chunk.embedding).not_to be_nil
      end
    end

    it "raises if title is missing" do
      expect { described_class.new.call(title: "", raw_content: raw_content) }
        .to raise_error(ActiveRecord::RecordInvalid)
    end
  end
end
