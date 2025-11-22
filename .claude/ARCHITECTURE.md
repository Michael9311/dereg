# eCFR Point-in-Time Analyzer - Architecture

## Overview

A Rails application that provides point-in-time analysis of the entire Electronic Code of Federal Regulations (eCFR), allowing users to query the CFR as it existed on any specific date from 2017 onwards.

## System Components

### 1. Data Collection Layer

**Purpose:** Scrape and store historical eCFR data

**Components:**
- `EcfrClient` - HTTP client for eCFR API interactions
- `VersionScraper` - Scrapes version metadata for all titles
- `ContentScraper` - Fetches and stores full XML snapshots
- `RemovedContentScraper` - Specifically handles removed sections

**Storage:**
- `ContentVersion` model - Version metadata index
- `Snapshot` model - Full XML content storage
- `Section` model - Parsed section-level content

### 2. Processing Layer

**Purpose:** Parse XML and extract regulatory text

**Components:**
- `XmlParser` - Parses eCFR XML format
- `StructureBuilder` - Builds hierarchical regulatory structure
- `DiffAnalyzer` - Compares versions to identify changes

### 3. Query Layer

**Purpose:** Enable point-in-time queries

**Components:**
- `PointInTimeQuery` - Query interface for specific dates
- `ChangeTracker` - Track changes between dates
- `SectionFinder` - Locate sections across time

### 4. API/UI Layer

**Purpose:** Expose data to users (future phase)

**Components:**
- REST API endpoints
- Web interface for browsing historical CFR
- Export functionality

## Data Flow

```
1. Version Metadata Collection
   eCFR API (/versions) → VersionScraper → ContentVersion (database)

2. Snapshot Collection
   ContentVersion (removed sections) → ContentScraper → Snapshot (database)
   ContentVersion (all change dates) → ContentScraper → Snapshot (database)

3. Content Parsing
   Snapshot (XML) → XmlParser → Section (database)

4. Point-in-Time Query
   User query (date) → PointInTimeQuery → Section (filtered by date) → Results
```

## Database Schema (High-Level)

### ContentVersion (existing)
- Metadata about all content versions
- Tracks removed sections with dates
- Index for discovering what existed when

### Snapshot (new)
- Full XML content for title/date combinations
- Large BLOB/TEXT storage
- One snapshot per title per significant date

### Section (new)
- Parsed section content
- Hierarchical structure (title → chapter → part → section)
- Valid date ranges (from/to)
- Full regulatory text

### Change (new, optional)
- Tracks specific changes between versions
- Links to before/after snapshots
- Change type (added, modified, removed)

## Key Design Decisions

### 1. Store Both XML and Parsed Content
- **XML snapshots:** Preserve exact historical state
- **Parsed sections:** Enable efficient querying
- Trade-off: More storage for faster queries

### 2. Incremental Scraping
- Start with version metadata (already done)
- Fetch snapshots only for dates with changes
- Parse on-demand or in background jobs

### 3. Handle Removed Content Explicitly
- Query `ContentVersion.where(removed: true)`
- Fetch historical XML before removal date
- Store with `removed_on` timestamp

### 4. Date-Based Partitioning
- Snapshots organized by date
- Sections have valid_from/valid_to dates
- Enables efficient temporal queries

## Scalability Considerations

### Storage
- 50 titles × ~8 years × ~365 days = ~146,000 potential snapshots
- But: Only fetch snapshots on change dates (much fewer)
- Title 1 example: 421 versions over 8 years = ~53 snapshots/year
- Estimated: ~10,000-20,000 total snapshots for all titles

### Performance
- Index by date, title, part for fast queries
- Cache frequently accessed snapshots
- Use background jobs for scraping
- Consider partitioning large tables by date range

## Technology Stack

- **Rails 8.0.1** - Application framework
- **SQLite** - Database (may need PostgreSQL for production scale)
- **Solid Queue** - Background job processing
- **HTTParty** - HTTP client for API calls
- **Nokogiri** - XML parsing (to be added)

## Future Enhancements

1. **Real-time Updates:** Daily scraping to stay current
2. **Diff Visualization:** Show exact changes between dates
3. **Search:** Full-text search across historical versions
4. **API:** RESTful API for external access
5. **Export:** Generate PDFs of historical CFR sections
6. **Alerts:** Notify when specific regulations change
