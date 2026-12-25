require "spec_helper"
require "support/active_record"
require "ostruct"

app_require "repositories/story_repository"

describe StoryRepository do
  def entry(attributes = {})
    OpenStruct.new({
      id: "https://example.com/posts/1",
      url: "https://example.com/posts/1",
      title: "A Story About Things",
      content: "<p>first version</p>",
      summary: nil,
      published: Time.now,
      categories: []
    }.merge(attributes))
  end

  describe ".add" do
    let(:feed) { create_feed(name: "Example") }

    it "stores a new story with its title hash, categories and domains" do
      domains = StoryRepository.add(entry(categories: %w(ruby rss)), feed, {})

      story = Story.find_by!(feed_id: feed.id)
      domain = Domain.find_by!(domain: "https://example.com")
      expect(story.title).to eq("A Story About Things")
      expect(story.titlehash).to eq(Utils.get_titlehash("A Story About Things"))
      expect(story.categories).to eq(%w(ruby rss))
      expect(story.permalink).to eq("https://example.com/posts/1")
      expect(story.entry_id).to eq("posts/1")
      expect(story.permalink_domain_id).to eq(domain.id)
      expect(story.entry_id_domain_id).to eq(domain.id)
      expect(story.is_read).to be false
      expect(domains.keys).to eq(["https://example.com"])
    end

    it "splits a single comma separated category string" do
      StoryRepository.add(entry(categories: ['{"Ruby", "RSS"}']), feed, {})

      expect(Story.find_by!(feed_id: feed.id).categories).to eq(%w(ruby rss))
    end

    it "accepts entries that have no categories at all" do
      plain = Struct.new(:id, :url, :title, :content, :summary, :published)
                    .new("https://example.com/p/9", "https://example.com/p/9", "Plain", "body", nil, Time.now)

      StoryRepository.add(plain, feed, {})

      expect(Story.find_by!(feed_id: feed.id).categories).to eq([])
    end

    it "keeps the whole entry id when the feed does not dedupe on it" do
      feed.update!(dedupe_entryid: false, dedupe_permalink: false)

      StoryRepository.add(entry, feed, {})

      story = Story.find_by!(feed_id: feed.id)
      expect(story.entry_id).to eq("https://example.com/posts/1")
      expect(story.permalink_domain_id).to eq(0)
      expect(Domain.count).to eq(0)
    end

    it "blanks bodies that are only a comments link" do
      StoryRepository.add(entry(content: '<a href="https://example.com/c">Comments</a>'), feed, {})

      expect(Story.find_by!(feed_id: feed.id).body).to eq("")
    end

    context "when the same title arrives again from another feed" do
      let(:other_feed) { create_feed(name: "Mirror") }
      let(:crosspost) do
        entry(id: "https://mirror.example.org/a/1", url: "https://mirror.example.org/a/1",
              title: "a story, about THINGS", content: "<p>mirrored copy</p>", categories: %w(rss news))
      end

      before { StoryRepository.add(entry(categories: %w(ruby rss)), feed, {}) }

      it "records a cross-post on the original instead of adding a story" do
        expect { StoryRepository.add(crosspost, other_feed, {}) }.not_to(change { Story.count })

        story = Story.find_by!(feed_id: feed.id)
        mirror = Domain.find_by!(domain: "https://mirror.example.org")
        expect(story.categories).to eq(%w(ruby rss news))
        expect(story.crosspost_links).to eq(["a/1"])
        expect(story.crosspost_feed_ids).to eq([other_feed.id])
        expect(story.crosspost_domain_ids).to eq([mirror.id])
      end

      it "does not repeat a cross-post it has already recorded" do
        2.times { StoryRepository.add(crosspost, other_feed, {}) }

        story = Story.find_by!(feed_id: feed.id)
        expect(story.crosspost_links).to eq(["a/1"])
        expect(story.crosspost_feed_ids).to eq([other_feed.id])
      end
    end
  end

  describe ".entry_id_forms" do
    it "returns the id and its path after the domain" do
      expect(StoryRepository.entry_id_forms("https://example.com/posts/1"))
        .to eq(["https://example.com/posts/1", "posts/1"])
    end

    it "returns one form for ids that are not urls" do
      expect(StoryRepository.entry_id_forms("abc123")).to eq(["abc123"])
    end
  end

  describe ".exists?" do
    let(:feed) { create_feed }

    it "finds a story stored under the shortened entry id" do
      create_story(feed: feed, entry_id: "posts/1")

      expect(StoryRepository.exists?("https://example.com/posts/1", feed.id)).to be true
    end

    it "finds a story stored under the whole entry id" do
      create_story(feed: feed, entry_id: "https://example.com/posts/1")

      expect(StoryRepository.exists?("https://example.com/posts/1", feed.id)).to be true
    end

    it "does not match the same entry id in another feed" do
      create_story(feed: create_feed, entry_id: "posts/1")

      expect(StoryRepository.exists?("https://example.com/posts/1", feed.id)).to be false
    end
  end

  describe ".search" do
    it "finds stories by words in the title" do
      match = create_story(title: "Minimum wages and employment")
      create_story(title: "Something unrelated")

      expect(StoryRepository.search("wages")).to eq([match])
    end

    it "treats quotes in the search term as text" do
      create_story(title: "Minimum wages and employment")

      expect(StoryRepository.search("wages'; DROP TABLE stories;--").to_a).to be_an(Array)
      expect(Story.count).to eq(1)
    end
  end
end
