module SearchSettings
  # Maximum cosine distance for a chunk to be considered relevant.
  # Cosine distance ranges from 0 (identical) to 1 (orthogonal/unrelated).
  # Lower values = stricter matching; raise this if too few results appear.
  KNN_DISTANCE_THRESHOLD = 0.6

  # Number of top chunks returned per query.
  KNN_DEFAULT_K = 5
end
