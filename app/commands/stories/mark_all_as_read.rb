require_relative "../../repositories/story_repository"

class MarkAllAsRead
  def initialize(story_ids, repository = StoryRepository)
    @story_ids = story_ids
    @repo = repository
  end

  def mark_as_read_bulk
    @repo.fetch_by_ids_for_bulk(@story_ids).update_all(is_read: true,bulk_read:true)
  end
  def mark_as_read
    @repo.fetch_by_ids(@story_ids).update_all(is_read: true)
  end
end
