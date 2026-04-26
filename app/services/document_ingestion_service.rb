class DocumentIngestionService
  ChunkContent = Struct.new(:content)

  def call(title:, raw_content:)
    document = Document.create!(title: title, raw_content: raw_content)
    chunk_data = Chunker.new(raw_content).call

    # Build IDF from ALL existing chunks + new chunks for global consistency
    raw_chunks = chunk_data.map { |c| ChunkContent.new(c[:content]) }
    existing_chunks = Chunk.where.not(document_id: document.id)
    all_corpus = existing_chunks.to_a + raw_chunks
    idf_weights = Vectorizer.compute_corpus_idf(all_corpus)

    chunk_data.each do |cd|
      result = Vectorizer.new(cd[:content], idf_weights: idf_weights).call

      document.chunks.create!(
        position:    cd[:position],
        content:     cd[:content],
        term_vector: result.term_weights,
        embedding:   result.embedding_array
      )
    end

    document
  end
end
