class AddNotesTagsAndCategoriesToStories < ActiveRecord::Migration[5.2]
  COLUMNS = {
    notes: [:string, {}],
    tags: [:string, { array: true }],
    categories: [:string, { array: true }],
    bulk_read: [:boolean, {}]
  }.freeze

  def up
    COLUMNS.each do |name, (type, options)|
      add_column :stories, name, type, **options unless column_exists?(:stories, name)
    end
  end

  def down
    COLUMNS.each_key { |name| remove_column :stories, name }
  end
end
