class SearchesController < ApplicationController
  def new
  end

  def create
    query = params[:query].to_s.strip

    if query.blank?
      redirect_to new_search_path, alert: "Please enter a question."
      return
    end

    chunks = KnnSearcher.new(query).call
    result = AnswerBuilder.new(query, chunks).call

    @query   = query
    @answer  = result[:answer]
    @sources = result[:sources]

    render :show
  end
end
