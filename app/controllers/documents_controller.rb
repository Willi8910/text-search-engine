class DocumentsController < ApplicationController
  def index
    @documents = Document.recent
  end

  def show
    @document = Document.find(params[:id])
    @chunks = @document.chunks.order(:position)
  end

  def create
    title, content = resolve_title_and_content
    return if performed?

    document = DocumentIngestionService.new.call(title: title, raw_content: content)
    redirect_to documents_path, notice: "\"#{document.title}\" ingested (#{document.chunks.count} chunks)."
  rescue TextExtractor::UnsupportedFileType => e
    redirect_to documents_path, alert: e.message
  rescue ActiveRecord::RecordInvalid => e
    redirect_to documents_path, alert: e.message
  end

  private

  def resolve_title_and_content
    uploaded = params[:file]
    pasted   = params[:raw_content].to_s.strip
    title    = params[:title].to_s.strip

    if uploaded.present?
      content = TextExtractor.new(uploaded).call
      title   = title.presence || File.basename(uploaded.original_filename, ".*").humanize
      [ title, content ]
    elsif pasted.present?
      if title.blank?
        redirect_to documents_path, alert: "Title is required when pasting text."
        return
      end
      [ title, pasted ]
    else
      redirect_to documents_path, alert: "Provide a file or paste text content."
      nil
    end
  end

  public

  def destroy
    document = Document.find(params[:id])
    document.destroy
    redirect_to documents_path, notice: "Document deleted."
  end
end
