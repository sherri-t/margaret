require_relative "./application_record"

class Feed < ApplicationRecord
  has_many :stories, -> { order "published desc" }, dependent: :delete_all
  belongs_to :group

  validates_uniqueness_of :url
#grey: on hold
  enum :status, { green: 0, yellow: 1, red: 2, grey: 3 }
  
  # A paused feed is never fetched, by any route.
  def paused?
    pause == true
  end

  # frequency is the minimum number of minutes between fetches. Blank or zero
  # means "whenever a fetch runs".
  def due_for_fetch?(now = Time.now)
    return true if frequency.to_i <= 0 || last_attempted_at.nil?

    now - last_attempted_at >= frequency.to_i * 60
  end

  def status_bubble
    return "yellow" if status == "red" && stories.any?
    status
  end

  def unread_stories
    stories.where("is_read = ?", false)
  end
  def unread_stories_count
    stories.where("is_read = ?", false).count
  end
  def as_fever_json
    {
      id: id,
      favicon_id: 0,
      title: name,
      url: url,
      site_url: url,
      is_spark: 0,
      last_updated_on_time: last_fetched.to_i
    }
  end
end
