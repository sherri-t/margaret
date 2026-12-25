require "spec_helper"
require "support/active_record"
app_require "models/feed"
app_require "repositories/feed_repository"
app_require "tasks/fetch_feed"

describe "per-feed fetch settings" do
  describe "Feed#paused?" do
    it "is true only when pause is set" do
      expect(build_feed(pause: true)).to be_paused
      expect(build_feed(pause: false)).not_to be_paused
      expect(build_feed(pause: nil)).not_to be_paused
    end
  end

  describe "Feed#due_for_fetch?" do
    let(:now) { Time.utc(2026, 1, 1, 12, 0, 0) }

    it "is always due when no frequency is set" do
      expect(build_feed(frequency: nil, last_attempted_at: now)).to be_due_for_fetch(now)
      expect(build_feed(frequency: 0, last_attempted_at: now)).to be_due_for_fetch(now)
    end

    it "is due when the feed has never been attempted" do
      expect(build_feed(frequency: 60, last_attempted_at: nil)).to be_due_for_fetch(now)
    end

    it "is not due until the frequency has elapsed" do
      feed = build_feed(frequency: 60, last_attempted_at: now - (59 * 60))

      expect(feed).not_to be_due_for_fetch(now)
    end

    it "is due once the frequency has elapsed" do
      feed = build_feed(frequency: 60, last_attempted_at: now - (60 * 60))

      expect(feed).to be_due_for_fetch(now)
    end
  end

  describe "FeedRepository.mark_attempted" do
    it "records the time without moving updated_at" do
      feed = create_feed(name: "Quiet")
      feed.update_column(:updated_at, Time.utc(2020, 1, 1))
      stamp = Time.utc(2026, 1, 1, 12, 0, 0)

      FeedRepository.mark_attempted(feed, stamp)

      feed.reload
      expect(feed.last_attempted_at).to eq stamp
      expect(feed.updated_at).to eq Time.utc(2020, 1, 1)
    end
  end

  describe "FetchFeed against real feeds" do
    let(:parser) { class_double(Feedjira) }
    let(:client) { class_spy(HTTParty) }

    def fetch(feed, **options)
      FetchFeed.new(feed, parser: parser, client: client, logger: spy("logger")).update(**options)
    end

    it "never touches a paused feed" do
      feed = create_feed(name: "Resting", pause: true)

      fetch(feed, force: true)

      expect(client).not_to have_received(:get)
      expect(feed.reload.last_attempted_at).to be_nil
    end

    it "skips a feed that is not yet due and fetches it once it is" do
      feed = create_feed(name: "Slow host", frequency: 60, last_attempted_at: Time.now - 600)
      allow(parser).to receive(:parse).and_return(double(title: "Slow host", feed_url: feed.url, entries: [], last_modified: nil))

      fetch(feed)
      expect(client).not_to have_received(:get)

      feed.update_column(:last_attempted_at, Time.now - 3700)
      fetch(feed)
      expect(client).to have_received(:get)
      expect(feed.reload.last_attempted_at).to be_within(5).of(Time.now)
    end
  end
end
