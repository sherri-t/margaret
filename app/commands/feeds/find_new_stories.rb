require_relative "../../repositories/story_repository"

class FindNewStories

  def initialize(raw_feed, feed_id, last_fetched,latest_entry_id = nil)
    @raw_feed = raw_feed
    @feed_id = feed_id
    @last_fetched = last_fetched
    @latest_entry_id = latest_entry_id
    #STORY_AGE_THRESHOLD_DAYS = 100#100 #3
    @latest_entry_id.nil? ? @import_age=365 : @import_age=100
  end

  def new_stories
    stories = []
    @raw_feed.entries.each do |story|
      break if @latest_entry_id && StoryRepository.entry_id_forms(story.id).include?(@latest_entry_id)
      next if story_age_exceeds_threshold?(story) || StoryRepository.exists?(story.id, @feed_id)
      stories << story
    end
    stories
  end

  private

  def story_age_exceeds_threshold?(story)
    #STORY_AGE_THRESHOLD_DAYS.days
    max_age = Time.now - @import_age.days
    story.published && story.published < max_age
  end
end
