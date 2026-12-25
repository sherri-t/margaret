require "feedjira"
require "httparty"

require_relative "../repositories/story_repository"
require_relative "../repositories/feed_repository"
require_relative "../commands/feeds/find_new_stories"
require_relative "../utils/feed_discovery"


class FetchFeed
  attr_accessor :domains
  def initialize(feed, parser: Feedjira, client: HTTParty, logger: nil)
    @feed = feed
    @parser = parser
    @client = client
    @logger = logger
  end

  # Downloads the feed and stores any new stories. Feeds that are on hold
  # (grey) or paused are always skipped. A feed fetched more recently than its
  # frequency allows is skipped too, unless force is set, which the "update
  # this feed" button does. Marks the feed green on success and red on failure.
  def update(force: false)
    return if @feed.nil? || @feed.grey? || @feed.paused?
    return unless force || @feed.due_for_fetch?

    FeedRepository.mark_attempted(@feed)

    raw_feed = FeedDiscovery.new.get_feed_for_url(@feed.url, @parser, @client)
    raise "no parsable feed at #{@feed.url}" if raw_feed.nil?

    @domains = FeedRepository.get_domains
    new_entries_from(raw_feed).each do |entry|
      @domains = StoryRepository.add(entry, @feed, @domains)
    end
    FeedRepository.update_last_fetched(@feed, raw_feed.last_modified)

    FeedRepository.set_status(:green, @feed)
  rescue StandardError => e
    FeedRepository.set_status(:red, @feed)

    message = "Something went wrong when parsing #{@feed.url}: #{e}"
    @logger ? @logger.error(message) : warn(message)
  end

  # The rake tasks and background jobs call #fetch; the web UI calls #update.
  def fetch
    update
  end

  private

  def new_entries_from(raw_feed)
    finder = FindNewStories.new(raw_feed, @feed.id, @feed.last_fetched, latest_entry_id)
    finder.new_stories
  end

  def latest_entry_id
    return @feed.stories.first.entry_id unless @feed.stories.empty?
  end
end
