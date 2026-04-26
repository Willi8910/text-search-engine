require "rails_helper"
require "tempfile"

RSpec.describe TextExtractor do
  def make_upload(content, filename, content_type = "text/plain")
    tmp = Tempfile.new([ File.basename(filename, ".*"), File.extname(filename) ])
    tmp.binmode
    tmp.write(content)
    tmp.rewind

    ActionDispatch::Http::UploadedFile.new(
      tempfile: tmp,
      filename: filename,
      type: content_type
    )
  end

  describe "#call" do
    context "with a .txt file" do
      it "returns the file content as a string" do
        upload = make_upload("Hello world\n\nSecond paragraph.", "notes.txt")
        result = described_class.new(upload).call
        expect(result).to include("Hello world")
        expect(result).to include("Second paragraph")
      end

      it "handles UTF-8 encoded text" do
        upload = make_upload("Résumé: café and naïve", "utf8.txt")
        result = described_class.new(upload).call
        expect(result).to include("Résumé")
      end
    end

    context "with an unsupported extension" do
      it "raises UnsupportedFileType" do
        upload = make_upload("data", "file.csv")
        expect { described_class.new(upload).call }
          .to raise_error(TextExtractor::UnsupportedFileType, /Unsupported file type/)
      end
    end
  end
end
