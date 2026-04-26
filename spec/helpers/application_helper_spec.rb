require "rails_helper"

RSpec.describe ApplicationHelper, type: :helper do
  describe "#highlight_query_terms" do
    it "wraps matching words in <mark> tags" do
      result = helper.highlight_query_terms("Machine learning is great", "machine learning")
      expect(result).to include("<mark")
      expect(result).to include("Machine")
      expect(result).to include("learning")
    end

    it "is case-insensitive" do
      result = helper.highlight_query_terms("Ruby on Rails", "ruby rails")
      expect(result).to include("<mark")
    end

    it "HTML-escapes the text before highlighting" do
      result = helper.highlight_query_terms("<script>alert(1)</script> hello", "hello")
      expect(result).to include("&lt;script&gt;")
      expect(result).not_to include("<script>")
    end

    it "returns html_safe output" do
      result = helper.highlight_query_terms("some text", "text")
      expect(result).to be_html_safe
    end

    it "returns escaped text unchanged when query is blank" do
      result = helper.highlight_query_terms("plain text", "")
      expect(result).to eq("plain text")
    end

    it "does not highlight single-character terms" do
      result = helper.highlight_query_terms("a b c hello", "a b")
      expect(result).not_to include("<mark")
    end
  end
end
