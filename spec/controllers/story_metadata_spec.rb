require "spec_helper"
require "support/active_record"

app_require "controllers/stories_controller"

describe "StoriesController notes, categories and search" do
  let(:feed) { create_feed(name: "Example") }
  let(:story) { create_story(feed: feed, title: "Minimum wages and employment", published: Time.now) }

  describe "PUT /stories/:id" do
    it "saves a note on the story" do
      put "/stories/#{story.id}", { notes: "follow up on this" }.to_json

      expect(story.reload.notes).to eq("follow up on this")
    end

    it "saves categories without duplicates" do
      put "/stories/#{story.id}", { categories: %w(labor labor wages) }.to_json

      expect(story.reload.categories).to eq(%w(labor wages))
    end

    it "leaves notes and categories alone when they are not sent" do
      story.update!(notes: "keep me", categories: %w(labor))

      put "/stories/#{story.id}", { is_read: true }.to_json

      story.reload
      expect(story.is_read).to be true
      expect(story.notes).to eq("keep me")
      expect(story.categories).to eq(%w(labor))
    end
  end

  describe "GET /stories/search" do
    it "returns matching stories as JSON" do
      story
      create_story(feed: feed, title: "Something unrelated", published: Time.now)

      get "/stories/search", search: "wages"

      results = JSON.parse(last_response.body)
      expect(results.map { |result| result["id"] }).to eq([story.id])
      expect(results.first).to include("headline", "source", "pretty_date")
    end
  end

  describe "GET /story/:id" do
    it "shows a single story" do
      get "/story/#{story.id}"

      expect(last_response).to be_ok
      expect(last_response.body).to include("Minimum wages and employment")
    end
  end
end
