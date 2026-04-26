# Knowledge Assistant — Text Search Engine

A Ruby on Rails knowledge assistant where users upload text documents and ask questions. The system answers using only the uploaded content — no external AI APIs.

**Stack:** Ruby 3.2, Rails 8, PostgreSQL + pgvector, ERB, RSpec


https://github.com/user-attachments/assets/8e5ad8ff-e449-4d6c-9c6f-a7abb40158a1


---

## How It Works

### Pipeline Overview

```
                         INGESTION
Document ──► Chunker ──► Tokenize + Stem ──► TF-IDF ──► 2048-dim Embedding ──► PostgreSQL
                              │                                                    │
                              ▼                                                    ▼
                     term_vector (JSONB)                                embedding (pgvector)

                          SEARCH
Query ──► Tokenize + Stem ──► TF-IDF ──► 2048-dim Embedding
                │                              │
                ▼                              ▼
      Keyword Match (JSONB)          KNN Cosine Distance (pgvector)
                │                              │
                └──────── Merge + Rank ────────┘
                               │
                               ▼
                   Sentence Scoring + Extraction
                               │
                               ▼
                     Answer + Highlighted Sources
```

### Step-by-Step: From Query to Answer

Using the query **"How echeveria grows?"** as an example:

#### 1. Tokenization & Stemming (`Vectorizer#tokenize`)

```
"How echeveria grows?"
  → lowercase + strip punctuation: "how echeveria grows"
  → remove stop words (~80 common English words): ["echeveria", "grows"]
  → stem (strip suffixes): ["echeveria", "grow"]
```

Stemming reduces inflected words to a common root so that "grows", "growing", and "grow" all match the same token. The stemmer handles plurals (`-s`, `-es`, `-ies`), verb forms (`-ing`, `-ed`), and doubled consonants.

#### 2. TF-IDF Weighting (`Vectorizer#call`)

Each stemmed token gets a weight based on two factors:

- **TF (Term Frequency)** — How often the term appears in this text. Both terms appear once in 2 tokens, so TF = 0.5 each.
- **IDF (Inverse Document Frequency)** — How rare the term is across all chunks. Computed as `log(total_chunks / (chunks_containing_term + 1))`. Rare words like "echeveria" (in 8 of 1448 chunks) get a high IDF (~5.2); common words get low IDF.

The final weight is **TF × IDF** — frequent-in-this-text but rare-in-the-corpus terms score highest.

#### 3. Embedding (`Vectorizer#build_embedding`)

The TF-IDF weights are projected into a fixed **2048-dimensional vector**:

- Each term maps to a bucket deterministically: `Zlib.crc32("echeveria") % 2048` → bucket 1078
- The term's TF-IDF weight is added to that bucket
- The vector is **L2-normalized** to unit length (magnitude = 1)

This produces a sparse vector where only the text's terms' buckets are non-zero. Because both documents and queries use the same pipeline (tokenize → stem → TF-IDF → CRC32 bucket → normalize), their embeddings are directly comparable via cosine distance.

#### 4. Hybrid Search (`KnnSearcher#call`)

Search uses two complementary strategies:

**Primary — Keyword Matching:** Queries the `term_vector` JSONB column for chunks whose stored TF-IDF keys contain "echeveria" or "grow" (`term_vector->>'echeveria' IS NOT NULL`). These are guaranteed exact matches. Their cosine distance to the query is computed via pgvector's `<=>` operator for ranking.

**Secondary — KNN Embedding Search:** pgvector finds the nearest chunks by cosine distance (`ORDER BY embedding <=> query_vector`). Chunks within the configurable distance threshold (default 0.6) pass. This catches related content even without exact keyword overlap.

Results are merged: keyword matches first (sorted by distance), then KNN results.

#### 5. Answer Extraction (`AnswerBuilder#call`)

From the top chunks returned by search:

- Each chunk's text is split on sentence boundaries (`.` `!` `?`)
- Sentences are scored by **query term overlap** (how many stemmed query words appear), with **chunk distance** as a tiebreaker — closer chunks win among equal scores
- Sentences are deduplicated and the top 5 are joined into the answer
- Full chunk text is preserved as sources with highlighting

#### 6. Display & History

- Query terms are highlighted in both the answer and source text using `<mark>` tags
- The stemmed terms match with a `\w*` suffix pattern, so the stem "water" highlights "watering", "watered", "water" etc.
- Each search is persisted (query, answer, sources with cosine distance) for history

---

## Setup

### Prerequisites
- Ruby 3.2+
- PostgreSQL 14+ with [pgvector](https://github.com/pgvector/pgvector) extension
- Bundler

### pgvector Installation

```bash
# macOS (Homebrew — installs for PG 17/18)
brew install pgvector

# From source (for any PostgreSQL version)
cd /tmp && git clone --depth=1 https://github.com/pgvector/pgvector.git
cd pgvector
PG_CONFIG=/path/to/pg_config make && make install
```

### Application Setup

```bash
git clone <repo>
cd text-search-engine
bundle install
bundle exec rails db:create db:migrate
bundle exec rails server
```

Open http://localhost:3000

---

## Design Decisions and Tradeoffs

### TF-IDF vs Dense Embeddings
TF-IDF is computed entirely in Ruby with no GPU or external API. It handles exact keyword overlap well but misses semantic synonyms (e.g. "automobile" ≠ "car"). Dense embeddings (OpenAI, sentence-transformers) would understand meaning but require API calls or a local model.

### Hybrid Keyword + Vector Search
Pure vector search with hash-bucketed TF-IDF embeddings suffers from hash collisions — unrelated terms sharing a bucket can produce false positive matches. The hybrid approach uses direct keyword lookup on the JSONB `term_vector` column as the primary search method, with KNN embedding search as a fallback for broader matches. This combines the precision of keyword matching with the recall of vector similarity.

### CRC32 Deterministic Hashing
Each term maps to an embedding bucket via `Zlib.crc32(term) % 2048`. This is deterministic across processes and independent of vocabulary size, unlike Ruby's `String#hash` (randomized per process) or vocabulary-index-based mapping (changes as documents are added).

### Basic English Stemming
A lightweight suffix stripper reduces words to common roots: "grows"/"growing" → "grow", "succulents" → "succulent". This improves recall without adding gem dependencies. It handles the most common English inflections (`-s`, `-es`, `-ies`, `-ing`, `-ed`) while preserving uncommon words unchanged.

### pgvector KNN vs Ruby Loop
Storing embeddings in pgvector and using `ORDER BY embedding <=> query_vec` offloads the nearest-neighbor search to the database. This scales to millions of rows with an IVFFlat or HNSW index.

### Extractive vs Generative Answers
The answer is assembled from actual sentences in the source documents. This prevents hallucinations and makes every answer fully traceable to a source. The tradeoff is less fluent phrasing compared to a generative LLM.

### 2048-Dimensional Embeddings
With ~12,000 unique stemmed tokens in the corpus, 2048 dimensions gives ~5.8 terms per bucket on average, keeping hash collisions manageable. Larger dimensions reduce collisions further but increase storage and query cost.

### Global IDF at Ingest Time
IDF weights are computed from all existing chunks when a new document is ingested, ensuring consistency between ingestion-time and query-time term weighting. The tradeoff is that ingesting a new document is O(total_chunks) for IDF computation.

### Chunk Overlap
Each chunk overlaps with the start of the next by 50 characters. This reduces the chance of a relevant passage being split across two chunks, at the cost of minor redundancy in search results.
