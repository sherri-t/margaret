require "feedbag"
require "feedjira"
require "httparty"
require 'xmlsimple'
require 'digest'


class FeedDiscovery
  def discover(url, finder = Feedbag, parser = Feedjira, client = HTTParty)
    get_feed_for_url(url, parser, client) do
      urls = finder.find(url)
      return false if urls.empty?

      get_feed_for_url(urls.first, parser, client) do
        return false
      end
    end
  end
  # Fetches and parses the feed at url. When nothing parsable is found (or the
  # request fails) it yields to the block if one is given, otherwise returns nil.
  def get_feed_for_url(url, parser, client)
    response = client.get(url).to_s
    feed = parse_response(response, url, parser)
    feed.feed_url ||= url
    feed
  rescue StandardError
    yield if block_given?
  end

  # Tries the standard parser first, then falls back to parse_x for RDF-style
  # feeds it cannot handle. JSON feeds get no fallback.
  def parse_response(response, url, parser)
    return parser.parse(response) if url.end_with?("json")

    feed = begin
      parser.parse(response)
    rescue StandardError
      nil
    end
    feed = parse_x(response, url) if feed.nil? || feed.title.nil?
    feed
  end

  def parse_x(xbody,url)
    result = XmlSimple.xml_in xbody, { 'ForceArray' => false, 'AttrPrefix' => true }
    #p result
    result["item"].is_a?(Array) ?  items=result["item"] : items=[result["item"]] 
    if result["channel"].has_key?("date")
      lmdate=DateTime.parse("#{result["channel"]["date"]} 00:00:00 -05:00")
    elsif result["channel"].has_key?("lastBuildDate")
      lmdate=DateTime.parse("#{result["channel"]["lastBuildDate"]}")
    end
    jsonified={"version"=>"https://jsonfeed.org/version/1",
        "title"=>result["channel"]["title"],
        "home_page_url"=>result["channel"]["link"],
        "feed_url"=>url,

        "description"=>result["channel"]["description"],
        "expired"=>"",
        "last_modified"=>result["channel"]["date"],
        "items"=>""}
    entries=[]
  
    items.each do |item|
      if item["creator"].is_a?(Array)
        name={"name"=>item["creator"].join(" and ")}
      else
        name={"name"=>item["creator"]}
      end
      item["subject"].nil? ? subjects=[] : (item["subject"].is_a?(Array) ? subjects=item["subject"].collect{|x| x.gsub(";","").rstrip} : subjects=item["subject"].split("; "))
      entries<<{"id"=>item["link"],
        "url"=>item["link"],
        "external_url"=>item["link"],
        "title"=>item["title"], 
        "content_text"=>item["description"],
        "date_published"=>item["date"],
        "author"=>name,
        "tags"=>subjects}
    end
    jsonified["items"]=entries
    feed=Feedjira.parse(jsonified.to_json)
    feed.last_modified=lmdate
    return feed 
  rescue StandardError
    nil
  end
end
