require "rails_helper"

RSpec.describe Document, type: :model do
  describe "validations" do
    it "is valid with title and raw_content" do
      expect(build(:document)).to be_valid
    end

    it "is invalid without a title" do
      expect(build(:document, title: nil)).not_to be_valid
    end

    it "is invalid without raw_content" do
      expect(build(:document, raw_content: nil)).not_to be_valid
    end

    it "is invalid with a blank title" do
      expect(build(:document, title: "")).not_to be_valid
    end
  end

  describe "associations" do
    it "has many chunks" do
      doc = create(:document)
      chunk1 = create(:chunk, document: doc, position: 0)
      chunk2 = create(:chunk, document: doc, position: 1)
      expect(doc.chunks).to contain_exactly(chunk1, chunk2)
    end

    it "destroys chunks when deleted" do
      doc = create(:document)
      create(:chunk, document: doc, position: 0)
      expect { doc.destroy }.to change(Chunk, :count).by(-1)
    end
  end

  describe ".recent scope" do
    it "orders by created_at descending" do
      old = create(:document, created_at: 2.days.ago)
      newer = create(:document, created_at: 1.day.ago)
      expect(Document.recent.first).to eq(newer)
      expect(Document.recent.last).to eq(old)
    end
  end
end
