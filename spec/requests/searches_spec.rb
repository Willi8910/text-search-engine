require "rails_helper"

RSpec.describe "Searches", type: :request do
  describe "GET /searches/new" do
    it "returns 200" do
      get new_search_path
      expect(response).to have_http_status(:ok)
    end

    it "renders the question form" do
      get new_search_path
      expect(response.body).to include("question").or include("Question")
    end
  end

  describe "POST /searches" do
    before do
      DocumentIngestionService.new.call(
        title: "Ruby Programming",
        raw_content: "Ruby is an object-oriented programming language created by Matz.\n\n" \
                     "Rails is a web application framework written in Ruby for rapid development.\n\n" \
                     "Ruby gems are packages that extend the functionality of Ruby applications."
      )
    end

    it "returns 200 and renders the answer page" do
      post searches_path, params: { query: "ruby programming" }
      expect(response).to have_http_status(:ok)
    end

    it "displays an answer" do
      post searches_path, params: { query: "ruby programming" }
      expect(response.body).to include("Answer")
    end

    it "displays sources" do
      post searches_path, params: { query: "ruby programming" }
      expect(response.body).to include("Ruby Programming")
    end

    it "redirects when query is blank" do
      post searches_path, params: { query: "" }
      expect(response).to redirect_to(new_search_path)
    end
  end
end
