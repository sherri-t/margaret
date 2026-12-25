require 'digest'

require_relative "../models/domain"

module Utils
  # SHA-256 of the title reduced to lowercase letters and digits, so the same
  # story posted to several feeds hashes identically.
  def self.get_titlehash(title)
    gi = title.downcase.delete!("^[a-z0-9]")
    gi = title.downcase if gi.nil?
    Digest::SHA2.new(256).hexdigest gi
  end

  # The part of a URL after its domain, or the URL itself when it has none.
  def self.get_entry_path(url)
    return url if url.blank?

    split_url(url)[:path]
  end

  # Looks up (creating if needed) the domain row for a URL.
  #
  # `domains` is the cache built by FeedRepository.get_domains: domain name =>
  # [attributes hash]. Returns [match, domains], where match is the domain's
  # attributes plus :url (path after the domain) and :full (the original URL).
  def self.get_domain(url, domains)
    return [{ "id" => 0, :url => url, :full => url }, domains] if url.blank?

    parts = split_url(url)
    name = parts[:domain]

    unless domains.key?(name)
      record = Domain.create_with(ssl: parts[:ssl], http: parts[:http])
                     .find_or_create_by!(domain: name)
      domains = domains.merge(name => [record.attributes])
    end

    [domains[name][0].merge(url: parts[:path], full: url), domains]
  end

  # Splits a URL on "/" and treats the first segment containing a dot as the
  # domain. The domain keeps its scheme when the URL had one.
  def self.split_url(url)
    http = url.start_with?('http')
    ssl = url.start_with?('https')
    segments = url.split("/")

    domain = nil
    index = 0
    found_domain = false
    segments.each_with_index do |segment, i|
      if found_domain
        index = i
        break
      end
      domain = segment
      found_domain = segment.include?(".")
    end

    domain = (ssl ? "https://" : "http://") + domain.to_s if http

    { domain: domain, ssl: ssl, http: http, path: segments[index..-1].join("/") }
  end
  private_class_method :split_url
end
