require "nokogiri"
require "uri"

module UrlHelpers
  # RFC 2396 parser: the default RFC 3986 parser has no ABS_URI pattern.
  ABS_RE = (defined?(URI::RFC2396_PARSER) ? URI::RFC2396_PARSER : URI::DEFAULT_PARSER).regexp[:ABS_URI]
  def expand_absolute_urls(content, base_url)
    doc = Nokogiri::HTML.fragment(content)

    [%w(a href), %w(img src), %w(video src)].each do |tag, attr|
      doc.css("#{tag}[#{attr}]").each do |node|
        url = node.get_attribute(attr)
        next if url =~ ABS_RE || base_url.nil?

        begin
          node.set_attribute(attr, URI.join(base_url, url).to_s)
        rescue URI::InvalidURIError
          # leave the url as it is when it cannot be parsed
        end
      end
    end

    doc.to_html
  end

  def normalize_url(url, base_url)
    uri = URI.parse(url.strip)
    if uri.relative?
      base_uri = URI.parse(base_url.strip)
      scheme = base_uri.scheme || "http"
      uri = URI.join("#{scheme}://#{base_uri.host}", uri)
    end

    uri.to_s
  end
end
