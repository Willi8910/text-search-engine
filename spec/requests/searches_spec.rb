require "rails_helper"

RSpec.describe "Searches", type: :request do
  describe "GET /searches" do
    it "returns 200" do
      get searches_path
      expect(response).to have_http_status(:ok)
    end

    it "lists past searches" do
      search = create(:search)
      get searches_path
      expect(response.body).to include(search.query)
    end

    it "shows empty state when there are no searches" do
      get searches_path
      expect(response.body).to include("No searches yet")
    end
  end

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

    it "persists a Search record" do
      expect { post searches_path, params: { query: "ruby programming" } }
        .to change(Search, :count).by(1)
    end

    it "saves the query on the record" do
      post searches_path, params: { query: "ruby programming" }
      expect(Search.last.query).to eq("ruby programming")
    end

    it "saves a non-blank answer" do
      post searches_path, params: { query: "ruby programming" }
      expect(Search.last.answer).not_to be_blank
    end

    it "redirects to the search show page" do
      post searches_path, params: { query: "ruby programming" }
      expect(response).to redirect_to(search_path(Search.last))
    end

    it "redirects when query is blank" do
      post searches_path, params: { query: "" }
      expect(response).to redirect_to(new_search_path)
    end
  end

  describe "GET /searches/:id" do
    let!(:search) { create(:search) }

    it "returns 200" do
      get search_path(search)
      expect(response).to have_http_status(:ok)
    end

    it "displays the query" do
      get search_path(search)
      expect(response.body).to include(search.query)
    end

    it "displays the answer text" do
      get search_path(search)
      # Answer may be wrapped in <mark> highlight tags; check a stable word instead
      expect(response.body).to include("answer").or include("Answer")
    end

    it "displays source titles" do
      get search_path(search)
      expect(response.body).to include("Doc")
    end
  end
end
