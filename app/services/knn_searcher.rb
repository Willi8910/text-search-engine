class KnnSearcher
  DEFAULT_K = 5

  def initialize(query, k: DEFAULT_K)
    @query = query.to_s
    @k = k
  end

  def call
    return [] if Chunk.count.zero?

    # Compute IDF and vocabulary from all persisted chunks
    all_chunks = Chunk.all
    idf_weights = Vectorizer.compute_corpus_idf(all_chunks)
    vocabulary   = Vectorizer.build_vocabulary(all_chunks)

    result = Vectorizer.new(@query, idf_weights: idf_weights, vocabulary: vocabulary).call
    query_vec = result.embedding_array

    return [] if query_vec.all?(&:zero?)

    Chunk.nearest_neighbors(:embedding, query_vec, distance: "cosine")
         .limit(@k)
         .includes(:document)
  end
end
