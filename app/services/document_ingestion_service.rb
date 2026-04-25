class DocumentIngestionService
  ChunkContent = Struct.new(:content)

  def call(title:, raw_content:)
    document = Document.create!(title: title, raw_content: raw_content)
    chunk_data = Chunker.new(raw_content).call

    # Build corpus-level IDF and vocabulary from raw chunk data
    raw_chunks = chunk_data.map { |c| ChunkContent.new(c[:content]) }
    idf_weights = Vectorizer.compute_corpus_idf(raw_chunks)
    vocabulary   = Vectorizer.build_vocabulary(raw_chunks)

    chunk_data.each do |cd|
      result = Vectorizer.new(cd[:content], idf_weights: idf_weights, vocabulary: vocabulary).call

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
