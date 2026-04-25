# Knowledge Assistant — Text Search Engine

A Ruby on Rails knowledge assistant where users upload text documents and ask questions. The system answers using only the uploaded content — no external AI APIs.

**Stack:** Ruby 3.2, Rails 8, PostgreSQL + pgvector, ERB, RSpec

---

## How It Works

```
User → ERB Views → Controllers (thin) → Services → PostgreSQL (pgvector)
                          ↓
               [Documents] [Chunks]
                          ↓
          [Ingestion] [KNN Search] [Answer]
```

1. **Ingest**: Upload a document → split into overlapping chunks → compute TF-IDF weights per chunk → store as pgvector embeddings.
2. **Search**: Type a question → embed the query with the same TF-IDF pipeline → find the K nearest chunks using cosine distance in SQL → extract and rank the most relevant sentences → return answer + sources.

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

## Architecture

### Data Model

| Table       | Key columns                                      |
|-------------|--------------------------------------------------|
| `documents` | `title`, `raw_content`                           |
| `chunks`    | `document_id`, `position`, `content`, `term_vector` (JSONB), `embedding` (vector 512) |

### Services

| Service | Responsibility |
|---------|----------------|
| `Chunker` | Splits raw text into overlapping segments (paragraph-first, window fallback) |
| `Vectorizer` | Computes TF-IDF weights and projects to a 512-dim float vector |
| `DocumentIngestionService` | Orchestrates chunking + vectorisation + persistence |
| `KnnSearcher` | Builds query embedding, runs `ORDER BY embedding <=> query LIMIT K` |
| `AnswerBuilder` | Scores and extracts sentences, deduplicates, formats sources |

### Routes

| Method | Path | Action |
|--------|------|--------|
| GET | `/` | Documents list + upload form |
| POST | `/documents` | Ingest a new document |
| DELETE | `/documents/:id` | Remove document and its chunks |
| GET | `/searches/new` | Question form |
| POST | `/searches` | Query → answer + sources |

---

## Running Tests

```bash
bundle exec rspec             # all 59 specs
bundle exec rspec spec/models/
bundle exec rspec spec/services/
bundle exec rspec spec/requests/
```

---

## Design Decisions and Tradeoffs

### TF-IDF vs Dense Embeddings
TF-IDF is computed entirely in Ruby with no GPU or external API. It handles exact keyword overlap well but misses semantic synonyms (e.g. "automobile" ≠ "car"). Dense embeddings (OpenAI, sentence-transformers) would understand meaning but require API calls or a local model.

### pgvector KNN vs Ruby Loop
Storing embeddings in pgvector and using `ORDER BY embedding <=> query_vec LIMIT K` offloads the nearest-neighbour search to the database. This is more efficient than loading all chunks into Ruby and sorting, and scales to millions of rows with an IVFFlat or HNSW index.

### Extractive vs Generative Answers
The answer is assembled from actual sentences in the source documents. This prevents hallucinations and makes every answer fully traceable to a source. The tradeoff is less fluent phrasing compared to a generative LLM.

### Fixed 512-Dimensional Embeddings
Each term is hashed into a fixed 512-dimensional space using `term.hash % 512`. This means all vectors always have the same dimension (required by pgvector), and no schema changes are needed as the corpus grows. The cost is occasional hash collisions between different terms sharing a bucket.

### Corpus IDF at Ingest Time
IDF weights are recomputed across the chunks of the document being ingested (not globally). This is fast and self-contained per upload but IDF values are document-local. A full re-vectorisation across all documents would give more accurate relative term weighting at scale.

### Chunk Overlap
Each chunk overlaps with the start of the next by 50 characters. This reduces the chance of a query boundary falling exactly at a chunk split, at the cost of minor redundancy in search results.
