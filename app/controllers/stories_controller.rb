require_relative "../repositories/story_repository"
require_relative "../commands/stories/mark_all_as_read"

class Margaret < Sinatra::Base
  get "/news" do
    @unread_stories = StoryRepository.unread    
    erb :index
  end

  get "/feed/:feed_id" do
    @feed = FeedRepository.fetch(params[:feed_id])
    
    @stories = StoryRepository.feed(params[:feed_id])
    @unread_stories = @stories.find_all { |story| !story.is_read }

    erb :feed
  end
  get "/story/:id" do
    @stories = [StoryRepository.fetch(params[:id])]
    @feed = @stories.first.feed
    erb :story
  end
  get "/stories/item" do
    redirect to("/story/#{params[:id]}")
  end
  get "/archive" do
    @read_stories = StoryRepository.read(params[:page])

    erb :archive
  end

  get "/starred" do
    @starred_stories = StoryRepository.starred(params[:page])

    erb :starred
  end
  get "/stories/search" do
    search_results = StoryRepository.search(params[:search])
    json search_results
  end
  
  put "/stories/:id" do
    # Rack 3 no longer rewinds the body after parsing form parameters.
    request.body.rewind if request.body.respond_to?(:rewind)
    json_params = JSON.parse(request.body.read, symbolize_names: true)
    story = StoryRepository.fetch(params[:id])
    story.is_read = !!json_params[:is_read]
    story.keep_unread = !!json_params[:keep_unread]
    story.is_starred = !!json_params[:is_starred]
    story.categories = json_params[:categories].uniq if (!json_params[:categories].nil? && !json_params[:categories].empty?)
    story.notes = json_params[:notes] if !json_params[:notes].nil?
    StoryRepository.save(story)
  end
  post "/stories/mark_all_as_read" do
    MarkAllAsRead.new(params[:story_ids]).mark_as_read

    redirect to("/news")
  end
  post "/stories/mark_all_as_read_bulk" do
    MarkAllAsRead.new(params[:story_ids]).mark_as_read

    redirect to("/feeds")
  end
end
