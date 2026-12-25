require_relative "./application_record"
require_relative "./feed"
require 'pg_search'
class Story < ApplicationRecord
  include PgSearch::Model
  pg_search_scope :search_title, against: :title
  belongs_to :feed

  validates_uniqueness_of :entry_id, scope: :feed_id

  UNTITLED = "[untitled]".freeze

  def headline
    title.nil? ? UNTITLED : strip_html(title)[0, 50]
  end
  def lead
    strip_html(body)[0, 100]
  end
  def storyid
      id
  end
  def source
    feed.name
  end

  def pretty_date
    published.strftime("%B %e, %Y")
  end

  def as_json(_options = {})
    super(methods: [:headline, :lead, :source, :pretty_date, :storyid])
  end

  def as_fever_json
    {
      id: id,
      feed_id: feed_id,
      title: title,
      author: source,
      html: body,
      url: permalink,
      is_saved: is_starred ? 1 : 0,
      is_read: is_read ? 1 : 0,
      created_on_time: published.to_i,
      note: notes,
      has_note: notes.nil? ? 0:1
    }
  end

  private

  def strip_html(contents)
    #Loofah.fragment(contents).text
    Loofah.fragment(contents).to_text
  end
end
