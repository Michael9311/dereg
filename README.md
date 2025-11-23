# Regometer - Federal Regulation Analytics

A comprehensive platform for analyzing federal regulatory data from the eCFR (Electronic Code of Federal Regulations). Track word counts, historical trends, and regulatory changes across agencies and topics.

🔗 **Live Application:** https://regometer.com

## Features

- **Agency Analytics:** Track word counts, growth rates (1-year, 5-year), and historical trends for all federal agencies
- **Topic Analysis:** Cross-agency regulatory topics using SQLite FTS5 full-text search with BM25 ranking
- **Historical Tracking:** Point-in-time queries and timeline visualizations of regulatory changes
- **Content Checksums:** MD5 hashing to detect content changes beyond word count
- **RESTful JSON API:** Programmatic access at `/api/v1/agencies` and `/api/v1/topics`
- **API Documentation:** Complete reference with code examples at `/developers`

## Tech Stack

- **Ruby 3.3.6** with **Rails 8.0.1**
- **SQLite3** for all data (including background jobs via Solid Queue)
- **Hotwire** (Turbo + Stimulus) for reactive UI
- **Tailwind CSS** for styling
- **Chart.js** for data visualizations
- **Kamal** for containerized deployment

## Setup

```bash
# Install dependencies and setup database
bin/setup

# Start development server with Tailwind watcher
bin/dev

# Start background job worker (separate terminal)
bin/jobs
```

## Data Pipeline

```bash
# 1. Import agencies from eCFR API
bin/rails agencies:import

# 2. Download XML snapshots (sampled for efficiency)
bin/rails scraper:download_sampled_snapshots

# 3. Parse snapshots into structured data
bin/rails scraper:parse_snapshots

# 4. Build FTS5 search index for topics
bin/rails topics:rebuild_fts_index

# 5. Extract topics using keyword matching
bin/rails topics:extract_from_sections

# 6. Compute agency snapshots and analytics
bin/rails agencies:compute_snapshots
bin/rails agencies:compute_checksums
bin/rails agencies:compute_aggregates

# 7. Compute topic snapshots and analytics
bin/rails topics:compute_snapshots
bin/rails topics:compute_aggregates
```

## Requirements

- Ruby 3.3.6
- SQLite 3.8.0+
- Node.js (for JavaScript imports)

## Deployment

Uses Kamal for Docker-based deployment:

```bash
kamal setup    # First time only
kamal deploy   # Deploy application
kamal app logs # View logs
```

## API Usage

```bash
# List all agencies
curl https://regometer.com/api/v1/agencies

# Get agency details
curl https://regometer.com/api/v1/agencies/1

# Get agency statistics
curl https://regometer.com/api/v1/agencies/1/stats

# List topics
curl https://regometer.com/api/v1/topics
```

See `/developers` for complete API documentation.

## License

Built by Michael Pell
