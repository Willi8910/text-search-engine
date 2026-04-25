require "rails_helper"

RSpec.describe Chunk, type: :model do
  describe "validations" do
    it "is valid with all required attributes" do
      expect(build(:chunk)).to be_valid
    end

    it "requires a document" do
      expect(build(:chunk, document: nil)).not_to be_valid
    end

    it "requires position" do
      expect(build(:chunk, position: nil)).not_to be_valid
    end

    it "requires content" do
      expect(build(:chunk, content: nil)).not_to be_valid
    end
  end

  describe "associations" do
    it "belongs to a document" do
      chunk = create(:chunk)
      expect(chunk.document).to be_a(Document)
    end
  end
end
