class Chunker
  MIN_LENGTH = 50
  WINDOW_SIZE = 400
  OVERLAP = 50

  def initialize(text)
    @text = text.to_s
  end

  def call
    chunks = split_by_paragraphs
    chunks = split_by_window if chunks.empty?
    chunks.reject { |c| c[:content].length < MIN_LENGTH }
  end

  private

  def split_by_paragraphs
    paragraphs = @text.split(/\n{2,}/).map(&:strip).reject(&:empty?)
    return [] if paragraphs.length < 2

    paragraphs.each_with_index.map do |para, idx|
      content = if idx < paragraphs.length - 1
        overlap = paragraphs[idx + 1][0, OVERLAP]
        "#{para} #{overlap}".strip
      else
        para
      end
      { content: content, position: idx }
    end
  end

  def split_by_window
    chunks = []
    position = 0
    start = 0

    while start < @text.length
      finish = start + WINDOW_SIZE
      content = @text[start, WINDOW_SIZE].to_s.strip
      break if content.empty?

      chunks << { content: content, position: position }
      start = finish - OVERLAP
      start = finish if start >= finish
      position += 1
    end

    chunks
  end
end
