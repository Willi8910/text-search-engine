class AnswerBuilder
  MAX_ANSWER_SENTENCES = 5

  def initialize(query, chunks)
    @query = query.to_s
    @chunks = chunks
  end

  def call
    return empty_result if @chunks.empty?

    query_terms = tokenize(@query)
    sentences = collect_sentences
    sentences = fallback_sentences if sentences.empty?

    scored = score_sentences(sentences, query_terms)
    top = pick_top(scored)

    {
      answer: top.map { |s| s[:text] }.join(" "),
      sources: build_sources
    }
  end

  private

  def empty_result
    { answer: "No relevant content found for your query.", sources: [] }
  end

  def collect_sentences
    @chunks.flat_map do |chunk|
      chunk.content.split(/(?<=[.!?])\s+/).map do |sent|
        { text: sent.strip, chunk: chunk }
      end
    end.reject { |s| s[:text].length < 20 }
  end

  # Used when no proper sentences are found (e.g. content without punctuation).
  # Treats each chunk as a single sentence unit.
  def fallback_sentences
    @chunks.map { |chunk| { text: chunk.content.strip, chunk: chunk } }
           .reject { |s| s[:text].empty? }
  end

  def tokenize(text)
    text.downcase.gsub(/[^a-z0-9\s]/, "").split
  end

  def score_sentences(sentences, query_terms)
    sentences.map do |s|
      words    = tokenize(s[:text])
      score    = words.count { |w| query_terms.include?(w) }
      distance = (s[:chunk].respond_to?(:neighbor_distance) && s[:chunk].neighbor_distance) || 1.0
      s.merge(score: score, distance: distance)
    end
  end

  def pick_top(scored)
    seen = Set.new
    # Primary sort: term overlap descending; secondary: chunk distance ascending
    scored.sort_by { |s| [ -s[:score], s[:distance] ] }
          .each_with_object([]) do |s, result|
            next if seen.include?(s[:text])
            seen.add(s[:text])
            result << s
            break result if result.size >= MAX_ANSWER_SENTENCES
          end
  end

  def build_sources
    @chunks.map do |chunk|
      {
        title: chunk.document.title,
        chunk_position: chunk.position,
        content: chunk.content,
        distance: chunk.respond_to?(:neighbor_distance) && chunk.neighbor_distance ? chunk.neighbor_distance.round(4) : nil
      }
    end.uniq { |s| [ s[:title], s[:chunk_position] ] }
  end
end
