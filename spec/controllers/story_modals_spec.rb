require "spec_helper"
require "support/active_record"

app_require "controllers/stories_controller"

# The story script looks these pop-ups up whenever a story is opened, so every
# page that lists stories has to include them. Without them, clicking a story
# on that page raises a script error and the story never opens.
describe "story pop-ups" do
  let!(:feed) { create_feed(name: "Sample") }
  let!(:read_story) { create_story(feed: feed, title: "Read", published: Time.now, is_read: true, is_starred: true) }
  let!(:unread_story) { create_story(feed: feed, title: "Unread", published: Time.now, is_read: false) }

  {
    "unread stories" => -> { "/news" },
    "archive" => -> { "/archive" },
    "starred" => -> { "/starred" },
    "a single feed" => -> { "/feed/#{feed.id}" },
    "a single story" => -> { "/story/#{read_story.id}" }
  }.each do |name, path|
    it "are present on the page for #{name}" do
      get instance_exec(&path)

      page = last_response.body
      expect(last_response).to be_ok
      expect(page).to have_tag("#note-modal #note-modal-edit-content", count: 1)
      expect(page).to have_tag("#category-modal #categories-modal-close", count: 1)
    end
  end
end
