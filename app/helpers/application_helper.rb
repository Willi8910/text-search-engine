require "cgi"

module ApplicationHelper
  # Highlights occurrences of query words inside +text+.
  # Uses CGI.escapeHTML on a plain String to avoid ActiveSupport::SafeBuffer's
  # gsub override (which escapes block return values in Rails 8), so <mark> tags
  # render correctly. XSS-safe: all text portions are HTML-escaped before wrapping.
  def highlight_query_terms(text, query)
    return h(text) if query.blank?

    terms = query.downcase
                 .gsub(/[^a-z0-9\s]/, "")
                 .split
                 .uniq
                 .reject { |w| w.length <= 1 || Vectorizer::STOP_WORDS.include?(w) }

    return h(text) if terms.empty?

    pattern = Regexp.union(terms.map { |t| /\b#{Regexp.escape(t)}\b/i })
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
