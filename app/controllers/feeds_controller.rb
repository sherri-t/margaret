require_relative "../repositories/feed_repository"
require_relative "../commands/feeds/add_new_feed"
require_relative "../commands/feeds/export_to_opml"
require_relative "../tasks/fetch_feeds"
require 'cgi'
class Margaret < Sinatra::Base
  helpers do
    # Reads the per-feed fetch settings out of the edit form. Only the fields
    # that were submitted are returned, so a caller that omits them changes
    # nothing. Checkboxes arrive as "1" or "0".
    def fetch_settings_from(params)
      settings = {}
      %i(pause dedupe_permalink dedupe_entryid).each do |key|
        settings[key] = params[key].to_s == "1" if params.key?(key.to_s)
      end
      if params.key?("frequency")
        minutes = params[:frequency].to_s.strip
        settings[:frequency] = minutes =~ /\A\d+\z/ && minutes.to_i.positive? ? minutes.to_i : nil
      end
      settings
    end
  end

  #Feed(id: integer, name: string, url: text, last_fetched: datetime, created_at: datetime, updated_at: datetime, status: integer, group_id: integer)
  get "/feeds" do
    @feeds = FeedRepository.list
    erb :'feeds/main'
  end
  get "/feeds/settings" do
    @feeds = FeedRepository.list
    erb :'feeds/index'
  end
  get "/feeds/update" do
    @feeds = FeedRepository.list
    @feeds.each { |f| FetchFeed.new(f).update }
    redirect to("/feeds")
  end
  get "/feed/:id/update" do
    feed = FeedRepository.fetch(params[:id])
    FetchFeed.new(feed).update(force: true)
    redirect to("/feed/#{params[:id]}")
  end

  get "/feeds/:id/edit" do
    @feed = FeedRepository.fetch(params[:id])
    erb :'feeds/edit'
  end
  put "/feeds/:id" do
    feed = FeedRepository.fetch(params[:id])
    FeedRepository.update_feed(feed, params[:feed_name], params[:feed_url], params[:group_id],
                               fetch_settings_from(params))

    flash[:success] = "Success"
    redirect to("/feeds")
  end

  delete "/feeds/:feed_id" do
    FeedRepository.delete(params[:feed_id])
    status 200
  end

  get "/feeds/new" do
    @feed_url = params[:feed_url]
    erb :'feeds/add'
  end

  post "/feeds/new" do
    @feed_url = params[:feed_url]
    feed = AddNewFeed.add(@feed_url)
    if feed && feed.valid?
      #FetchFeeds.enqueue([feed])
      ff=FetchFeed.new(feed)
      ff.update()

    elsif feed
      flash.now[:error] = "Already subscribed."
      erb :'feeds/add'
    else
      flash.now[:error] = "404"
      erb :'feeds/add'
    end
    
  end
post "/feeds" do
    @feed_url = params[:feed_url]

    feed = AddNewFeed.add(@feed_url)
      if feed && feed.valid?
        #FetchFeeds.enqueue([feed])
        ff=FetchFeed.new(feed)
        ff.update()
        #next
        flash[:success] = "Success"
        redirect to("/")
      elsif feed
        flash.now[:error] = "Subscribed"
        erb :'feeds/add'
      else
        flash.now[:error] = "404"
        erb :'feeds/add'
      end
    #end
  end
  get "/feeds/import" do
    erb :'feeds/import'
  end

  post "/feeds/import" do
    ImportFromOpml.import(params["opml_file"][:tempfile].read)

    redirect to("/feeds")
  end

  get "/feeds/export" do
    content_type "application/xml"
    attachment "margaret.opml"

    ExportToOpml.new(Feed.all).to_xml
  end

  # Declared last so it cannot shadow POST /feeds/new and POST /feeds/import.
  post "/feeds/:id" do
    @feed = FeedRepository.fetch(params[:id])
    FeedRepository.update_feed(@feed, @feed.name, @feed.url, @feed.group_id)
  end

end
