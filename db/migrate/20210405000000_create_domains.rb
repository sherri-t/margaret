class CreateDomains < ActiveRecord::Migration[5.2]
  def up
    return if table_exists?(:domains)

    create_table :domains, id: :serial do |t|
      t.string :domain
      t.boolean :ssl
      t.boolean :http
    end
  end

  def down
    drop_table :domains
  end
end
