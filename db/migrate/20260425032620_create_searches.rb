class CreateSearches < ActiveRecord::Migration[8.1]
  def change
    create_table :searches do |t|
      t.string :query, null: false
      t.text   :answer
      t.jsonb  :sources, default: []

      t.timestamps
    end

    add_index :searches, :created_at
  end
end
