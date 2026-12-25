class CreateSidenotes < ActiveRecord::Migration[5.2]
  def up
    return if table_exists?(:sidenotes)

    create_table :sidenotes, id: :serial do |t|
      t.integer :story_ids, array: true
      t.string :entry
      t.column :created_at, "timestamp with time zone",
               null: false, default: -> { "CURRENT_TIMESTAMP" }
      t.boolean :hidden
      t.string :entry_hash
    end
  end

  def down
    drop_table :sidenotes
  end
end
