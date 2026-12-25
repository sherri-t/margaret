require_relative "../models/feed"
require_relative "../models/domain"

class FeedRepository
  MIN_YEAR = 1970
  #Feed(id: integer, name: string, url: text, last_fetched: datetime, created_at: datetime, updated_at: datetime, status: integer, group_id: integer)

  def self.fetch(id)
    Feed.find(id)
  end

  def self.fetch_by_ids(ids)
    Feed.where(id: ids)
  end
  FETCH_SETTINGS = %i(pause frequency dedupe_permalink dedupe_entryid).freeze

  # settings may hold any of FETCH_SETTINGS; keys that are absent are left alone.
  def self.update_feed(feed, name, url, group_id = nil, settings = {})
    feed.name = name
    feed.url = url
    feed.group_id = group_id
    settings.slice(*FETCH_SETTINGS).each { |key, value| feed[key] = value }
    feed.save
  end

  # Uses update_column so that updated_at, which the feed list sorts and
  # displays by, only moves when a fetch actually changes something.
  def self.mark_attempted(feed, time = Time.now)
    feed.update_column(:last_attempted_at, time)
  end

  def self.update_last_fetched(feed, timestamp)
    return unless valid_timestamp?(timestamp, feed.last_fetched)
    feed.last_fetched = timestamp
    feed.save
  end

  def self.delete(feed_id)
    Feed.destroy(feed_id)
  end
  def self.set_status(status, feed)
    feed.status = status
    feed.save
  end
  def self.get_domains()
     Domain.all.map(&:attributes).group_by{|x|x["domain"]}
  end
  def self.list
    f=Feed.select('feeds.*, DATE_TRUNC(\'day\',feeds.updated_at) as lmt, COUNT(CASE WHEN is_read=false THEN 1 END) as active_record_is_so_dumb, CASE(COUNT(CASE WHEN is_read=false THEN 1 END)) WHEN 0 then 0 else 1 end as showFeed').left_joins(:stories).group('feeds.id').order('showFeed desc').order('lmt desc').order('active_record_is_so_dumb desc').limit(200)
  end
  def self.listo
    Feed.order("updated_at desc")
  end

  def self.in_group
    Feed.where("group_id IS NOT NULL")
  end

  def self.valid_timestamp?(new_timestamp, current_timestamp)
    new_timestamp && new_timestamp.year >= MIN_YEAR &&
      (current_timestamp.nil? || new_timestamp > current_timestamp)
  end
end
