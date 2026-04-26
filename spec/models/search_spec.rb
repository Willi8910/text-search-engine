require "rails_helper"

RSpec.describe Search, type: :model do
  describe "validations" do
    it "is valid with a query" do
      expect(build(:search)).to be_valid
    end

    it "is invalid without a query" do
      expect(build(:search, query: nil)).not_to be_valid
    end

    it "is invalid with a blank query" do
      expect(build(:search, query: "")).not_to be_valid
    end
  end

  describe ".recent scope" do
    it "orders by created_at descending" do
      old   = create(:search, created_at: 2.days.ago)
      newer = create(:search, created_at: 1.day.ago)
      expect(Search.recent.first).to eq(newer)
      expect(Search.recent.last).to eq(old)
    end
  end
end
