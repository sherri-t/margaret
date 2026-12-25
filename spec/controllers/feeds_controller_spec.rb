require "spec_helper"
require "support/active_record"

app_require "controllers/feeds_controller"

describe "FeedsController" do
  let(:feeds) { [FeedFactory.build, FeedFactory.build] }

  describe "GET /feeds" do
    it "renders a list of feeds" do
      expect(FeedRepository).to receive(:list).and_return(feeds)

      get "/feeds"

      page = last_response.body
      expect(page).to have_tag("ul#feed-list")
      expect(page).to have_tag("li.feed", count: 2)
    end

    it "displays message to add feeds if there are none" do
      expect(FeedRepository).to receive(:list).and_return([])

      get "/feeds"

      page = last_response.body
      expect(page).to have_tag("#add-some-feeds")
    end

    it "links to the add-feed page from the empty settings list" do
      get "/feeds/settings"

      expect(last_response.body).to have_tag("#add-some-feeds a", with: { href: "/feeds/new" }, text: "Add some feeds.")
    end
  end

  describe "GET /feeds/:feed_id/edit" do
    it "fetches a feed given the id" do
      feed = Feed.new(name: "Rainbows and unicorns", url: "example.com/feed")
      expect(FeedRepository).to receive(:fetch).with("123").and_return(feed)

      get "/feeds/123/edit"

      expect(last_response.body).to include("Rainbows and unicorns")
      expect(last_response.body).to include("example.com/feed")
    end
  end

  describe "PUT /feeds/:feed_id" do
    it "updates a feed given the id" do
      feed = FeedFactory.build(url: "example.com/atom")
      expect(FeedRepository).to receive(:fetch).with("123").and_return(feed)
      expect(FeedRepository).to receive(:update_feed).with(feed, "Test", "example.com/feed", nil, {})

      put "/feeds/123", feed_id: "123", feed_name: "Test", feed_url: "example.com/feed"

      expect(last_response).to be_redirect
    end

    it "updates a feed group given the id" do
      feed = FeedFactory.build(url: "example.com/atom")
      expect(FeedRepository).to receive(:fetch).with("123").and_return(feed)
      expect(FeedRepository).to receive(:update_feed).with(feed, feed.name, feed.url, "321", {})

      put "/feeds/123", feed_id: "123", feed_name: feed.name, feed_url: feed.url, group_id: "321"

      expect(last_response).to be_redirect
    end
  end

  describe "per-feed fetch settings" do
    it "shows the current settings on the edit form" do
      feed = create_feed(name: "Slow host", pause: true, frequency: 90, dedupe_entryid: false)

      get "/feeds/#{feed.id}/edit"

      page = last_response.body
      expect(page).to have_tag("input#feed-pause", with: { checked: "checked" })
      expect(page).to have_tag("input#feed-frequency", with: { value: "90" })
      expect(page).to have_tag("input#feed-dedupe-permalink", with: { checked: "checked" })
      expect(page).to have_tag("input#feed-dedupe-entryid")
      expect(page).not_to have_tag("input#feed-dedupe-entryid", with: { checked: "checked" })
    end

    it "offers to delete the feed from its edit page" do
      feed = create_feed(name: "Doomed")

      get "/feeds/#{feed.id}/edit"

      expect(last_response.body).to have_tag("button#delete-feed", with: { "data-id" => feed.id.to_s })
    end

    it "saves the settings from the edit form" do
      feed = create_feed(name: "Slow host")

      put "/feeds/#{feed.id}", feed_name: feed.name, feed_url: feed.url,
                               pause: "1", frequency: "120", dedupe_permalink: "0", dedupe_entryid: "1"

      feed.reload
      expect(feed.pause).to be true
      expect(feed.frequency).to eq 120
      expect(feed.dedupe_permalink).to be false
      expect(feed.dedupe_entryid).to be true
    end

    it "clears the frequency when it is left blank or is not a number" do
      feed = create_feed(name: "Slow host", frequency: 60)

      put "/feeds/#{feed.id}", feed_name: feed.name, feed_url: feed.url, frequency: ""
      expect(feed.reload.frequency).to be_nil

      feed.update(frequency: 60)
      put "/feeds/#{feed.id}", feed_name: feed.name, feed_url: feed.url, frequency: "soon"
      expect(feed.reload.frequency).to be_nil
    end

    it "leaves the settings alone when the request does not mention them" do
      feed = create_feed(name: "Slow host", pause: true, frequency: 60, dedupe_permalink: false)

      put "/feeds/#{feed.id}", feed_name: "Renamed", feed_url: feed.url

      feed.reload
      expect(feed.name).to eq "Renamed"
      expect(feed.pause).to be true
      expect(feed.frequency).to eq 60
      expect(feed.dedupe_permalink).to be false
    end

    it "marks paused feeds on the feed settings page" do
      create_feed(name: "Resting", pause: true)

      get "/feeds/settings"

      expect(last_response).to be_ok
      expect(last_response.body).to have_tag("li.feed .feed-paused", count: 1)
    end

    it "marks paused feeds in the feed list" do
      create_feed(name: "Resting", pause: true)
      create_feed(name: "Working")

      get "/feeds"

      expect(last_response.body).to have_tag("li.feed .feed-paused", count: 1)
    end
  end

  describe "DELETE /feeds/:feed_id" do
    it "deletes a feed given the id" do
      expect(FeedRepository).to receive(:delete).with("123")

      delete "/feeds/123"

      expect(last_response.status).to be 200
    end

    it "removes the feed and its stories" do
      feed = create_feed(name: "Doomed")
      create_story(feed: feed)
      kept = create_story(feed: create_feed(name: "Kept"))

      delete "/feeds/#{feed.id}"

      expect(Feed.exists?(feed.id)).to be false
      expect(Story.pluck(:id)).to eq([kept.id])
    end
  end

  describe "GET /feeds/new" do
    it "displays a form and submit button" do
      get "/feeds/new"

      page = last_response.body
      expect(page).to have_tag("form#add-feed-setup")
      expect(page).to have_tag("input#submit")
    end
  end

  describe "POST /feeds" do
    context "when the feed url is valid" do
      let(:feed_url) { "http://example.com/" }
      let(:valid_feed) { double(valid?: true) }

      it "adds the feed and fetches it straight away" do
        fetcher = instance_double(FetchFeed)
        expect(AddNewFeed).to receive(:add).with(feed_url).and_return(valid_feed)
        expect(FetchFeed).to receive(:new).with(valid_feed).and_return(fetcher)
        expect(fetcher).to receive(:update)

        post "/feeds", feed_url: feed_url

        expect(last_response.status).to be 302
        expect(URI.parse(last_response.location).path).to eq "/"
      end
    end

    context "when the feed url is invalid" do
      let(:feed_url) { "http://not-a-valid-feed.com/" }

      it "adds the feed and queues it to be fetched" do
        expect(AddNewFeed).to receive(:add).with(feed_url).and_return(false)

        post "/feeds", feed_url: feed_url

        page = last_response.body
        expect(page).to have_tag(".error")
      end
    end

    context "when the feed url is one we already subscribe to" do
      let(:feed_url) { "http://example.com/" }
      let(:invalid_feed) { double(valid?: false) }

      it "adds the feed and queues it to be fetched" do
        expect(AddNewFeed).to receive(:add).with(feed_url).and_return(invalid_feed)

        post "/feeds", feed_url: feed_url

        page = last_response.body
        expect(page).to have_tag(".error")
      end
    end
  end

  describe "GET /feeds/import" do
    it "displays the import options" do
      get "/feeds/import"

      page = last_response.body
      expect(page).to have_tag("input#opml_file")
      expect(page).to have_tag("a#add-single-feed", with: { href: "/feeds/new" })
    end

    it "prompts for feeds when there are none yet" do
      get "/feeds/import"

      expect(last_response.body).to have_tag("h1", text: "Add feeds to populate this page")
    end

    it "is a plain import page once feeds exist" do
      create_feed(name: "Existing")

      get "/feeds/import"

      page = last_response.body
      expect(page).to have_tag("h1", text: "Import")
      expect(page).not_to include("Add feeds to populate this page")
    end
  end

  describe "POST /feeds/import" do
    let(:opml_file) { Rack::Test::UploadedFile.new("spec/sample_data/subscriptions.xml", "application/xml") }

    it "parses the OPML and returns to the feed list" do
      expect(ImportFromOpml).to receive(:import).once

      post "/feeds/import", "opml_file" => opml_file

      expect(last_response.status).to be 302
      expect(URI.parse(last_response.location).path).to eq "/feeds"
    end
  end

  describe "GET /feeds/export" do
    let(:some_xml) { "<xml>some dummy opml</xml>" }
    before { allow(Feed).to receive(:all) }

    it "returns an OPML file" do
      expect_any_instance_of(ExportToOpml).to receive(:to_xml).and_return(some_xml)

      get "/feeds/export"

      expect(last_response.body).to eq some_xml
      expect(last_response.headers["Content-Type"]).to include "application/xml"
      expect(last_response.headers["Content-Disposition"]).to eq("attachment; filename=\"margaret.opml\"")
    end
  end
end
