require "rails_helper"

RSpec.describe "Documents", type: :request do
  describe "GET /documents" do
    it "returns 200" do
      get documents_path
      expect(response).to have_http_status(:ok)
    end

    it "displays existing documents" do
      doc = create(:document)
      get documents_path
      expect(response.body).to include(doc.title)
    end
  end

  describe "POST /documents" do
    let(:valid_params) do
      {
        title: "Test Doc",
        raw_content: "Machine learning is fascinating and widely used.\n\n" \
                     "Deep learning builds on machine learning with neural networks and layers.\n\n" \
                     "These techniques are used in many modern applications and products today."
      }
    end

    it "creates a document and redirects" do
      expect { post documents_path, params: valid_params }
        .to change(Document, :count).by(1)
      expect(response).to redirect_to(documents_path)
    end

    it "creates chunks for the document" do
      expect { post documents_path, params: valid_params }
        .to change(Chunk, :count).by_at_least(1)
    end

    it "redirects with alert when title is blank" do
      post documents_path, params: { title: "", raw_content: "some content" }
      expect(response).to redirect_to(documents_path)
      follow_redirect!
      expect(response.body).to include("required")
    end

    it "redirects with alert when content is blank" do
      post documents_path, params: { title: "Title", raw_content: "" }
      expect(response).to redirect_to(documents_path)
    end
  end

  describe "DELETE /documents/:id" do
    let!(:document) { create(:document) }

    it "destroys the document and redirects" do
      expect { delete document_path(document) }
        .to change(Document, :count).by(-1)
      expect(response).to redirect_to(documents_path)
    end
  end
end
