class CreateChunks < ActiveRecord::Migration[8.1]
  def change
    create_table :chunks do |t|
      t.references :document, null: false, foreign_key: true
      t.integer :position, null: false
      t.text :content, null: false
      t.jsonb :term_vector, default: {}
      t.vector :embedding, limit: 512

      t.timestamps
    end

    add_index :chunks, [ :document_id, :position ]
  end
end
