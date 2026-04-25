class DocumentsController < ApplicationController
  def index
    @documents = Document.recent
  end

  def create
    title = params[:title].to_s.strip
    content = params[:raw_content].to_s.strip

    if title.blank? || content.blank?
      redirect_to documents_path, alert: "Title and content are required."
      return
    end

    document = DocumentIngestionService.new.call(title: title, raw_content: content)
    redirect_to documents_path, notice: "\"#{document.title}\" ingested (#{document.chunks.count} chunks)."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to documents_path, alert: e.message
  end

  def destroy
    document = Document.find(params[:id])
    document.destroy
    redirect_to documents_path, notice: "Document deleted."
  end
end
