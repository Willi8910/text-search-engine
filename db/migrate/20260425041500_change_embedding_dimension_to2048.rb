class ChangeEmbeddingDimensionTo2048 < ActiveRecord::Migration[8.1]
  def up
    # pgvector can't cast 512-dim to 2048-dim, so drop and re-add
    remove_column :chunks, :embedding
    add_column :chunks, :embedding, :vector, limit: 2048
  end

  def down
    remove_column :chunks, :embedding
    add_column :chunks, :embedding, :vector, limit: 512
  end
end
