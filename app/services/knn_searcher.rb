class KnnSearcher
  DEFAULT_K = SearchSettings::KNN_DEFAULT_K
  DISTANCE_THRESHOLD = SearchSettings::KNN_DISTANCE_THRESHOLD

  def initialize(query, k: DEFAULT_K)
    @query = query.to_s
    @k = k
  end

  def call
    return [] if Chunk.count.zero?

    @query_terms = Vectorizer.new(@query).tokenize(@query)
    return [] if @query_terms.empty?

    all_chunks = Chunk.all
    idf_weights = Vectorizer.compute_corpus_idf(all_chunks)
    result = Vectorizer.new(@query, idf_weights: idf_weights).call
    @query_vec = result.embedding_array

    return [] if @query_vec.all?(&:zero?)

    # Primary: chunks whose term_vector contains query keywords
    keyword_results = find_keyword_matches

    # Secondary: KNN embedding search for broader semantic matches
    knn_results = find_knn_matches

    merge_results(keyword_results, knn_results)
  end

  private

  def find_keyword_matches
    conditions = @query_terms.map { |_| "term_vector->>? IS NOT NULL" }.join(" OR ")
    chunk_ids = Chunk.where(conditions, *@query_terms).pluck(:id)
    return [] if chunk_ids.empty?

    # Compute cosine distance via pgvector so neighbor_distance is available
    quoted_vec = Chunk.connection.quote("[#{@query_vec.join(",")}]")
    Chunk.where(id: chunk_ids)
         .select("chunks.*, (embedding <=> #{quoted_vec}) AS neighbor_distance")
         .preload(:document)
         .order("neighbor_distance")
         .to_a
  end

  def find_knn_matches
    Chunk.nearest_neighbors(:embedding, @query_vec, distance: "cosine")
         .limit(@k * 2)
         .includes(:document)
         .to_a
         .select { |c| c.neighbor_distance < DISTANCE_THRESHOLD }
  end

  def merge_results(keyword_chunks, knn_chunks)
    seen_ids = Set.new
    results = []

    # Keyword matches first — they directly contain query terms
    keyword_chunks.each do |c|
      results << c
      seen_ids << c.id
    end

    # Then KNN results not already included
    knn_chunks.each do |c|
      next if seen_ids.include?(c.id)
      results << c
      seen_ids << c.id
    end

    results.first(@k)
  end
end
