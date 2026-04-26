require "zlib"

class Vectorizer
  EMBEDDING_DIM = 2048

  STOP_WORDS = %w[
    a about above after again against all am an and any are aren't as at be
    because been before being below between both but by can't cannot could
    couldn't did didn't do does doesn't doing don't down during each few for
    from further get got had hadn't has hasn't have haven't having he he'd
    he'll he's her here here's hers herself him himself his how how's i i'd
    i'll i'm i've if in into is isn't it it's its itself let's me more most
    mustn't my myself no nor not of off on once only or other ought our ours
    ourselves out over own same shan't she she'd she'll she's should shouldn't
    so some such than that that's the their theirs them themselves then there
    there's these they they'd they'll they're they've this those through to too
    under until up very was wasn't we we'd we'll we're we've were weren't what
    what's when when's where where's which while who who's whom why why's will
    with won't would wouldn't you you'd you'll you're you've your yours yourself
    yourselves
  ].freeze

  Result = Struct.new(:term_weights, :embedding_array)

  def initialize(content, idf_weights: {})
    @content = content.to_s
    @idf_weights = idf_weights
  end

  def call
    tokens = tokenize(@content)
    tf = compute_tf(tokens)
    weights = compute_tfidf(tf)
    embedding = build_embedding(weights)
    Result.new(weights, embedding)
  end

  def self.compute_corpus_idf(chunks)
    total = chunks.size.to_f
    doc_freq = Hash.new(0)

    chunks.each do |chunk|
      tokens = new(chunk.content).send(:tokenize, chunk.content)
      tokens.uniq.each { |t| doc_freq[t] += 1 }
    end

    doc_freq.transform_values { |freq| Math.log(total / (freq + 1)) }
  end

  def self.build_vocabulary(chunks)
    tokens = Set.new
    chunks.each do |chunk|
      toks = new(chunk.content).send(:tokenize, chunk.content)
      tokens.merge(toks)
    end
    tokens.to_a.sort
  end

  def tokenize(text)
    text.downcase
        .gsub(/[^a-z0-9\s]/, "")
        .split
        .reject { |w| STOP_WORDS.include?(w) || w.length < 2 }
        .map { |w| stem(w) }
  end

  # Basic English suffix stripper — reduces inflected words to a common root
  # so "grows"/"growing"/"grew" and "succulent"/"succulents" share the same token.
  def stem(word)
    return word if word.length < 4

    # ies -> y  (berries -> berry, cities -> city)
    return word[0..-4] + "y" if word.end_with?("ies") && word.length > 4

    # es after sibilants (boxes -> box, watches -> watch)
    return word[0..-3] if word.end_with?("ses", "xes", "zes", "ches", "shes")

    # ing (watering -> water, running -> run)
    if word.end_with?("ing") && word.length > 5
      base = word[0..-4]
      return base[0..-2] if base[-1] == base[-2] # drop doubled consonant
      return base
    end

    # ed (watered -> water, stopped -> stop)
    if word.end_with?("ed") && word.length > 4
      base = word[0..-3]
      return base[0..-2] if base[-1] == base[-2]
      return base
    end

    # plural s (grows -> grow, plants -> plant) but not glass, focus
    return word[0..-2] if word.end_with?("s") && !word.end_with?("ss", "us") && word.length > 3

    word
  end

  private

  def compute_tf(tokens)
    return {} if tokens.empty?
    total = tokens.size.to_f
    freq = Hash.new(0)
    tokens.each { |t| freq[t] += 1 }
    freq.transform_values { |c| c / total }
  end

  def compute_tfidf(tf)
    tf.each_with_object({}) do |(term, tf_val), result|
      idf = @idf_weights.fetch(term, 1.0)
      result[term] = tf_val * idf
    end
  end

  def build_embedding(weights)
    vec = Array.new(EMBEDDING_DIM, 0.0)
    weights.each do |term, score|
      idx = Zlib.crc32(term) % EMBEDDING_DIM
      vec[idx] += score
    end
    normalize(vec)
  end

  def normalize(vec)
    mag = Math.sqrt(vec.sum { |v| v * v })
    return vec if mag.zero?
    vec.map { |v| v / mag }
  end
end
