require "cgi"

module ApplicationHelper
  # Highlights occurrences of query words inside +text+.
  # Stems query terms so "water" also highlights "watering", "watered", etc.
  # XSS-safe: all text portions are HTML-escaped before wrapping.
  def highlight_query_terms(text, query)
    return h(text) if query.blank?

    # Use Vectorizer's tokenize to get stemmed, stop-word-filtered terms
    terms = Vectorizer.new(query).tokenize(query).uniq
    return h(text) if terms.empty?

    # \w* after stem catches inflected forms (e.g. "water" matches "watering")
    pattern = Regexp.union(terms.map { |t| /\b#{Regexp.escape(t)}\w*\b/i })
    parts   = text.to_s.split(pattern, -1)
    matches = text.to_s.scan(pattern)

    result = +""
    parts.each_with_index do |part, i|
      result << CGI.escapeHTML(part)
      if (m = matches[i])
        result << "<mark style=\"background:#fef08a;border-radius:2px;padding:0 1px\">#{CGI.escapeHTML(m)}</mark>"
      end
    end
    result.html_safe
  end
end
