require "spec_helper"

app_require "utils/feed_discovery"

describe FeedDiscovery do
  let(:url) { "http://papers.example.org/rss" }
  let(:rdf) { File.read("spec/sample_data/rdf_feed.xml") }
  let(:client) { class_double(HTTParty, get: rdf) }

  describe "#parse_x" do
    it "converts an RDF feed into a feed with entries" do
      feed = FeedDiscovery.new.parse_x(rdf, url)

      expect(feed.title).to eq("Example Working Papers")
      expect(feed.feed_url).to eq(url)
      expect(feed.last_modified.to_date).to eq(Date.new(2021, 4, 1))
      expect(feed.entries.map(&:title)).to eq(["Paper One", "Paper Two"])
      expect(feed.entries.map(&:url)).to eq(%w(http://papers.example.org/p/1 http://papers.example.org/p/2))
    end

    it "turns subjects into categories and joins several authors" do
      first, second = FeedDiscovery.new.parse_x(rdf, url).entries

      expect(first.categories).to eq(%w(labor wages))
      expect(first.author).to eq("Ada Example and Grace Sample")
      expect(second.categories).to eq(%w(trade))
    end

    it "returns nil for something that is not a feed" do
      expect(FeedDiscovery.new.parse_x("<html><body>nope</body></html>", url)).to be_nil
      expect(FeedDiscovery.new.parse_x("not xml at all", url)).to be_nil
    end
  end

  describe "#get_feed_for_url" do
    it "falls back to the RDF reader when the parser raises" do
      parser = class_double(Feedjira)
      allow(parser).to receive(:parse).and_raise(Feedjira::NoParserAvailable)

      feed = FeedDiscovery.new.get_feed_for_url(url, parser, client)

      expect(feed.title).to eq("Example Working Papers")
    end

    it "falls back to the RDF reader when the parsed feed has no title" do
      parser = class_double(Feedjira, parse: double(title: nil))

      feed = FeedDiscovery.new.get_feed_for_url(url, parser, client)

      expect(feed.entries.size).to eq(2)
    end

    it "does not fall back for JSON feeds" do
      parser = class_double(Feedjira)
      allow(parser).to receive(:parse).and_raise(Feedjira::NoParserAvailable)

      expect(FeedDiscovery.new.get_feed_for_url("http://example.org/feed.json", parser, client)).to be_nil
    end

    it "returns nil when the download fails and no block is given" do
      allow(client).to receive(:get).and_raise(SocketError)

      expect(FeedDiscovery.new.get_feed_for_url(url, class_double(Feedjira), client)).to be_nil
    end

    it "yields when nothing parsable is found" do
      nothing = class_double(HTTParty, get: "<html></html>")
      parser = class_double(Feedjira)
      allow(parser).to receive(:parse).and_raise(Feedjira::NoParserAvailable)

      expect { |block| FeedDiscovery.new.get_feed_for_url(url, parser, nothing, &block) }.to yield_control
    end
  end
end
