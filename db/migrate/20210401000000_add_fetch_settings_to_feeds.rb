class AddFetchSettingsToFeeds < ActiveRecord::Migration[5.2]
  COLUMNS = {
    pause: [:boolean, {}],
    frequency: [:integer, {}],
    dedupe_permalink: [:boolean, { default: true, null: false }],
    dedupe_entryid: [:boolean, { default: true, null: false }]
  }.freeze

  def up
    COLUMNS.each do |name, (type, options)|
      add_column :feeds, name, type, **options unless column_exists?(:feeds, name)
    end
  end

  def down
    COLUMNS.each_key { |name| remove_column :feeds, name }
  end
end
