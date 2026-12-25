# When the feed was last actually downloaded. last_fetched holds the feed's own
# last-modified time, so it cannot be used to space out fetches.
class AddLastAttemptedAtToFeeds < ActiveRecord::Migration[5.2]
  def up
    add_column :feeds, :last_attempted_at, :datetime unless column_exists?(:feeds, :last_attempted_at)
  end

  def down
    remove_column :feeds, :last_attempted_at
  end
end
