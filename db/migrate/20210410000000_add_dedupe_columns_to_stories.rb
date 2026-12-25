class AddDedupeColumnsToStories < ActiveRecord::Migration[5.2]
  COLUMNS = {
    crosspost_feed_ids: [:integer, { array: true }],
    titlehash: [:string, {}],
    reading_list: [:boolean, {}],
    crosspost_links: [:string, { array: true }],
    crosspost_domain_ids: [:integer, { array: true }],
    permalink_domain_id: [:integer, {}],
    entry_id_domain_id: [:integer, {}]
  }.freeze

  def up
    COLUMNS.each do |name, (type, options)|
      add_column :stories, name, type, **options unless column_exists?(:stories, name)
    end

    # Looked up on every story insert to detect cross-posted duplicates.
    add_index :stories, :titlehash unless index_exists?(:stories, :titlehash)
  end

  def down
    remove_index :stories, :titlehash if index_exists?(:stories, :titlehash)
    COLUMNS.each_key { |name| remove_column :stories, name }
  end
end
