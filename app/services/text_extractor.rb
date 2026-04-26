class TextExtractor
  SUPPORTED_TYPES = %w[application/pdf text/plain].freeze
  SUPPORTED_EXTENSIONS = %w[.pdf .txt].freeze

  class UnsupportedFileType < StandardError; end

  def initialize(uploaded_file)
    @file = uploaded_file
  end

  def call
    ext = File.extname(@file.original_filename.to_s).downcase

    case ext
    when ".pdf"
      extract_pdf
    when ".txt"
      extract_txt
    else
      raise UnsupportedFileType, "Unsupported file type \"#{ext}\". Please upload a .pdf or .txt file."
    end
  end

  private

  def extract_pdf
    reader = PDF::Reader.new(@file.path)
    pages  = reader.pages.map { |page| page.text.to_s.strip }.reject(&:empty?)
    raise UnsupportedFileType, "PDF appears to be empty or image-only (no extractable text)." if pages.empty?
    pages.join("\n\n")
  end

  def extract_txt
    @file.read.force_encoding("UTF-8").encode("UTF-8", invalid: :replace, undef: :replace, replace: "")
  end
end
