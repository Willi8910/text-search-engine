class SearchesController < ApplicationController
  def index
    @searches = Search.recent
  end

  def new
  end

  def create
    query = params[:query].to_s.strip

    if query.blank?
      redirect_to new_search_path, alert: "Please enter a question."
      return
    end

    chunks  = KnnSearcher.new(query).call
    result  = AnswerBuilder.new(query, chunks).call

    @search = Search.create!(
      query:   query,
      answer:  result[:answer],
      sources: result[:sources]
    )

    redirect_to search_path(@search)
  end

  def show
    @search = Search.find(params[:id])
  end
end
