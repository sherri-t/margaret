require_relative "../helpers/url_helpers"
require_relative "../helpers/utils"
require_relative "../models/story"
require_relative "../utils/content_sanitizer"
require_relative "../utils/sample_story"

class StoryRepository
  extend UrlHelpers
  include Utils
  def self.add(entry, feed,domains)
    body=extract_content(entry)
    body="" if body.rstrip.downcase.include?('>comments<')    
    #have to modify categories here since it's hard to intercept feed jira parsing at discovery level. easier
    ##to gather all parsed feeds and modify input format before we do the db insert
    entry_categories = entry.respond_to?(:categories) ? Array(entry.categories) : []
    (entry_categories.count==1) ?
      thiscat=entry_categories[0].split(",").collect{|x| "#{x.downcase.gsub("\"","").gsub("{","").gsub("}","").rstrip.lstrip}"} : thiscat=entry_categories
    title=extract_title(entry)
    thash=Utils.get_titlehash(title)
    dupes=get_dupes(feed.id,thash,body)
    permalink_url=extract_url(entry, feed)
    if (feed.dedupe_permalink)
      permalink_result=Utils.get_domain(permalink_url,domains)
      permalink=permalink_result[0]
      domains=permalink_result[1]
    else
     permalink= {"id"=>0,:url=>permalink_url, :full=>permalink_url}
    end
    if (feed.dedupe_entryid)
      entry_id_result=Utils.get_domain(entry.id,domains)
      entry_id = entry_id_result[0]
      domains = entry_id_result[1]
    else
      entry_id= {"id"=>0,:url=>entry.id, :full=>entry.id}
    end
    if !dupes.empty?
      story=dupes[0]
      upd_categories=((story.categories || []) + thiscat).uniq
      upd_xpost_links=((story.crosspost_links || []) + [permalink[:url]]).uniq
      upd_xpost_feedids=((story.crosspost_feed_ids || []) + [feed.id]).uniq
      upd_xpost_domains=((story.crosspost_domain_ids || []) + [permalink["id"]]).uniq

      story.update(categories: upd_categories,crosspost_links: upd_xpost_links,crosspost_feed_ids: upd_xpost_feedids, crosspost_domain_ids: upd_xpost_domains)
    else
    
        Story.create(feed: feed,
                 title: title,
                 #permalink: permalink[:url],
                 permalink:permalink[:full],
                 body: body,
                 is_read: false,
                 is_starred: false,
                 published: entry.published || Time.now,
                 entry_id: entry_id[:url],
                 categories:thiscat,
                 titlehash:thash,
                 permalink_domain_id:permalink["id"],
                 entry_id_domain_id:entry_id["id"]
                )
    end
    return domains
  end
  def self.fetch(id)
    Story.find(id)
  end
  def self.search(term)
    Story.search_title(term)
  end
  def self.fetch_by_ids(ids)
    Story.where(id: ids)
  end
  def self.fetch_by_ids_for_bulk(ids)
    Story.where(id: ids).where(is_read: false)
  end
  def self.get_dupes_rpec(ids)
    story_list=Story.where(id:ids).where("permalink like 'http://d.repec.org%'")
  end
  def self.fetch_unread_by_timestamp(timestamp)
    timestamp = Time.at(timestamp.to_i)
    Story.where("stories.created_at < ?", timestamp).where(is_read: false)
  end

  def self.fetch_unread_by_timestamp_and_group(timestamp, group_id)
    fetch_unread_by_timestamp(timestamp).joins(:feed).where(feeds: { group_id: group_id })
  end

  def self.fetch_unread_for_feed_by_timestamp(feed_id, timestamp)
    timestamp = Time.at(timestamp.to_i)
    Story.where(feed_id: feed_id).where("created_at < ? AND is_read = ?", timestamp, false)
  end

  def self.save(story)
    story.save
  end

  # An entry id is stored whole or as its path after the domain, depending on
  # the feed's dedupe_entryid setting, so match either form.
  def self.entry_id_forms(id)
    [id, Utils.get_entry_path(id)].uniq
  end
  def self.exists?(id,feed_id)
     Story.exists?(entry_id: entry_id_forms(id), feed_id: feed_id)
  end
  def self.get_dupes(feed_id,hash,body)
    Story.where(titlehash:hash).where('body != ?',body).order("published")
  end
  def self.unread
    Story.where(is_read: false).order("published desc").includes(:feed)
  end

  def self.unread_since_id(since_id)
    unread.where("id > ?", since_id)
  end

  def self.feed(feed_id)
    #select CONCAT(d.domain,'/',s.permalink) as permalink,s.* from stories s join domains d on d.id=s.permalink_domain_id 
    Story.where("feed_id = ?", feed_id).order("published desc").includes(:feed)
  end

  def self.read(page = 1)
    Story.where(is_read: true).includes(:feed)
         .order("published desc").page(page).per_page(20)
  end

  def self.starred(page = 1)
    Story.where(is_starred: true).includes(:feed)
         .order("published desc").page(page).per_page(20)
  end

  def self.all_starred
    Story.where(is_starred: true)
  end

  def self.unstarred_read_stories_older_than(num_days)
    Story.where(is_read: true, is_starred: false)
         .where("published <= ?", num_days.days.ago)
  end

  def self.read_count
    Story.where(is_read: true).count
  end

  def self.extract_url(entry, feed)
    return entry.enclosure_url if entry.url.nil? && entry.respond_to?(:enclosure_url)

    normalize_url(entry.url, feed.url) unless entry.url.nil?
  end

  def self.extract_content(entry)
    sanitized_content = ""

    if entry.content
      if entry.content.is_a?(String)
        sanitized_content = ContentSanitizer.sanitize(entry.content)
      else
        sanitized_content = "#{entry.content}"
      end
    elsif entry.summary
      sanitized_content = ContentSanitizer.sanitize(entry.summary)
    end

    if entry.url.present?
      expand_absolute_urls(sanitized_content, entry.url)
    else
      sanitized_content
    end
  end

  def self.extract_title(entry)
    return ContentSanitizer.sanitize(entry.title) if entry.title.present?
    return ContentSanitizer.sanitize(entry.summary) if entry.summary.present?

    "There isn't a title for this story"
  end

  def self.samples
    [
      SampleStory.new("Darin' Fireballs", "Why you should trade your firstborn for a Retina iPad"),
      SampleStory.new("TechKrunch", "SugarGlidr raises $1.2M Series A for Social Network for Photo Filters"),
      SampleStory.new("Lambda Da Ultimate", "Flimsy types are the new hotness")
    ]
  end
end
