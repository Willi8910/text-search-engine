require "rails_helper"
require "tempfile"

RSpec.describe "Documents", type: :request do
  def txt_upload(content, filename = "doc.txt")
    tmp = Tempfile.new([ "doc", ".txt" ])
    tmp.write(content)
    tmp.rewind
    Rack::Test::UploadedFile.new(tmp.path, "text/plain", true, original_filename: filename)
  end
  describe "GET /documents/:id" do
    let(:document) { create(:document) }
    let!(:chunk) { create(:chunk, document: document, position: 0) }

    it "returns 200" do
      get document_path(document)
      expect(response).to have_http_status(:ok)
    end

    it "shows the document title" do
      get document_path(document)
      expect(response.body).to include(document.title)
    end

    it "shows chunk content" do
      get document_path(document)
      expect(response.body).to include(chunk.content)
    end

    it "shows the term vector keys" do
      get document_path(document)
      expect(response.body).to include("sample")
    end

    it "returns 404 for unknown document" do
      get document_path(id: 0)
      expect(response).to have_http_status(:not_found)
    end
  end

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

    context "with a .txt file upload" do
      let(:content) do
        "Ruby is a dynamic programming language.\n\n" \
        "It emphasizes simplicity and productivity.\n\n" \
        "Rails is the most popular Ruby web framework."
      end

      it "creates a document from the file" do
        expect { post documents_path, params: { file: txt_upload(content, "ruby.txt") } }
          .to change(Document, :count).by(1)
        expect(response).to redirect_to(documents_path)
      end

      it "uses the filename as the title when title is blank" do
        post documents_path, params: { file: txt_upload(content, "my_notes.txt"), title: "" }
        follow_redirect!
        expect(response.body).to include("My notes")
      end

      it "prefers an explicit title over the filename" do
        post documents_path, params: { file: txt_upload(content), title: "Custom Title" }
        expect(Document.last.title).to eq("Custom Title")
      end
    end

    context "with an unsupported file type" do
      it "redirects with an alert" do
        tmp = Tempfile.new([ "data", ".csv" ])
        tmp.write("col1,col2")
        tmp.rewind
        upload = Rack::Test::UploadedFile.new(tmp.path, "text/csv", true, original_filename: "data.csv")
        post documents_path, params: { file: upload }
        expect(response).to redirect_to(documents_path)
        follow_redirect!
        expect(response.body).to include("Unsupported")
      end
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
