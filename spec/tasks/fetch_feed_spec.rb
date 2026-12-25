require "spec_helper"
app_require "tasks/fetch_feed"

describe FetchFeed do
  let(:daring_fireball) do
    double(id: 1,
           url: "http://daringfireball.com/feed",
           last_fetched: Time.new(2013, 1, 1),
           stories: [],
           grey?: false,
           paused?: false,
           due_for_fetch?: true)
  end
  let(:client) { class_spy(HTTParty) }

  def parsed_feed(attributes = {})
    double({ title: "Daring Fireball", feed_url: "http://daringfireball.com/feed",
             last_modified: Time.new(2012, 12, 31), entries: [] }.merge(attributes))
  end

  def fetcher(parser, feed: daring_fireball, logger: spy("logger"))
    FetchFeed.new(feed, parser: parser, client: client, logger: logger)
  end

  before do
    allow(StoryRepository).to receive(:add) { |_entry, _feed, domains| domains }
    allow(FeedRepository).to receive(:update_last_fetched)
    allow(FeedRepository).to receive(:set_status)
    allow(FeedRepository).to receive(:mark_attempted)
    allow(FeedRepository).to receive(:get_domains).and_return({})
  end

  describe "#fetch" do
    it "is the same operation as #update" do
      task = fetcher(class_double(Feedjira))
      expect(task).to receive(:update).with(no_args)

      task.fetch
    end

    context "when the feed is paused" do
      it "does not download or store anything, even when forced" do
        paused = double(url: "http://example.com/feed", grey?: false, paused?: true)
        parser = class_double(Feedjira)

        expect(parser).not_to receive(:parse)
        expect(FeedRepository).not_to receive(:mark_attempted)
        expect(FeedRepository).not_to receive(:set_status)

        fetcher(parser, feed: paused).update(force: true)
      end
    end

    context "when the feed was fetched more recently than its frequency allows" do
      let(:not_due) do
        double(id: 1, url: "http://example.com/feed", last_fetched: nil, stories: [],
               grey?: false, paused?: false, due_for_fetch?: false)
      end

      it "skips the feed" do
        parser = class_double(Feedjira)

        expect(parser).not_to receive(:parse)
        expect(FeedRepository).not_to receive(:mark_attempted)

        fetcher(parser, feed: not_due).fetch
      end

      it "fetches anyway when forced" do
        parser = class_double(Feedjira, parse: parsed_feed)

        expect(FeedRepository).to receive(:mark_attempted).with(not_due)
        expect(FeedRepository).to receive(:set_status).with(:green, not_due)

        fetcher(parser, feed: not_due).update(force: true)
      end
    end

    context "when the feed is on hold (grey)" do
      it "does not download or store anything" do
        on_hold = double(url: "http://example.com/feed", grey?: true)
        parser = class_double(Feedjira)

        expect(parser).not_to receive(:parse)
        expect(StoryRepository).not_to receive(:add)
        expect(FeedRepository).not_to receive(:set_status)

        fetcher(parser, feed: on_hold).fetch
      end
    end

    context "when there is no feed" do
      it "does nothing" do
        expect(FeedRepository).not_to receive(:set_status)

        fetcher(class_double(Feedjira), feed: nil).fetch
      end
    end

    context "when no new posts have been added" do
      it "should not add any new posts" do
        parser = class_double(Feedjira, parse: parsed_feed)
        allow_any_instance_of(FindNewStories).to receive(:new_stories).and_return([])

        expect(StoryRepository).not_to receive(:add)

        fetcher(parser).fetch
      end
    end

    context "when new posts have been added" do
      let(:now) { Time.now }
      let(:new_story) { double("new story") }
      let(:old_story) { double("old story") }
      let(:parser) do
        class_double(Feedjira, parse: parsed_feed(last_modified: now, entries: [new_story, old_story]))
      end

      before { allow_any_instance_of(FindNewStories).to receive(:new_stories).and_return([new_story]) }

      it "should only add posts that are new" do
        expect(StoryRepository).to receive(:add).with(new_story, daring_fireball, {}).and_return({})
        expect(StoryRepository).not_to receive(:add).with(old_story, anything, anything)

        fetcher(parser).fetch
      end

      it "passes the domain cache from one story to the next" do
        second_story = double("second story")
        allow_any_instance_of(FindNewStories).to receive(:new_stories).and_return([new_story, second_story])
        grown_cache = { "http://example.com" => [{ "id" => 7 }] }

        expect(StoryRepository).to receive(:add).with(new_story, daring_fireball, {}).and_return(grown_cache)
        expect(StoryRepository).to receive(:add).with(second_story, daring_fireball, grown_cache).and_return(grown_cache)

        task = fetcher(parser)
        task.fetch

        expect(task.domains).to eq(grown_cache)
      end

      it "should update the last fetched time for the feed" do
        expect(FeedRepository).to receive(:update_last_fetched).with(daring_fireball, now)

        fetcher(parser).fetch
      end
    end

    context "feed status" do
      it "sets the status to green if things are all good" do
        parser = class_double(Feedjira, parse: parsed_feed)

        expect(FeedRepository).to receive(:set_status).with(:green, daring_fireball)

        fetcher(parser).fetch
      end

      it "sets the status to red if the response is not a feed" do
        parser = class_double(Feedjira, parse: 404)

        expect(FeedRepository).to receive(:set_status).with(:red, daring_fireball)

        fetcher(parser).fetch
      end

      it "sets the status to red and logs when the download fails" do
        logger = spy("logger")
        allow(client).to receive(:get).and_raise(SocketError, "no route")

        expect(FeedRepository).to receive(:set_status).with(:red, daring_fireball)

        fetcher(class_double(Feedjira), logger: logger).fetch

        expect(logger).to have_received(:error).with(/daringfireball/)
      end

      it "sets the status to red when storing a story fails" do
        parser = class_double(Feedjira, parse: parsed_feed(entries: [double]))
        allow_any_instance_of(FindNewStories).to receive(:new_stories).and_return([double])
        allow(StoryRepository).to receive(:add).and_raise(ActiveRecord::StatementInvalid)

        expect(FeedRepository).to receive(:set_status).with(:red, daring_fireball)
        expect(FeedRepository).not_to receive(:set_status).with(:green, daring_fireball)

        fetcher(parser).fetch
      end
    end
  end
end
