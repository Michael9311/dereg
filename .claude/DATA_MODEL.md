# Data Model Design - Point-in-Time eCFR Analyzer

## Existing Models

### ContentVersion
**Status:** ✓ Implemented

**Purpose:** Index of all content versions across all titles

**Schema:**
```ruby
create_table :content_versions do |t|
  t.date :date                    # Effective date
  t.date :amendment_date          # Amendment date
  t.date :issue_date              # Federal Register publication date
  t.string :identifier            # Section number (e.g., "§ 1.1")
  t.string :name                  # Section title
  t.string :part                  # Part number
  t.string :subpart               # Subpart letter (optional)
  t.string :title                 # Title number
  t.string :version_type          # Usually "section"
  t.boolean :substantive          # Substantive change flag
  t.boolean :removed              # Removal/repeal flag
  t.timestamps
end

# Indexes
add_index :content_versions, :title
add_index :content_versions, :part
add_index :content_versions, :date
add_index :content_versions, [:title, :part, :identifier]
add_index :content_versions, [:title, :part, :identifier, :date, :issue_date],
          unique: true, name: "index_content_versions_uniqueness"
```

**Scopes:**
```ruby
scope :by_title, ->(title) { where(title: title) }
scope :by_part, ->(part) { where(part: part) }
scope :substantive_only, -> { where(substantive: true) }
scope :active, -> { where(removed: false) }
```

**Current Data:**
- Title 1: 421 versions
- Title 2: 3,331 versions
- Title 3: 31 versions
- Total: 3,783 versions

**Usage:**
- Discover what sections existed when
- Identify removed sections
- Determine dates to fetch full snapshots

## New Models to Implement

### Snapshot

**Purpose:** Store full XML content for title/date combinations

**Schema:**
```ruby
create_table :snapshots do |t|
  t.string :title, null: false              # Title number
  t.date :snapshot_date, null: false        # Date of snapshot
  t.string :part                            # Part number (if partial snapshot)
  t.text :xml_content, limit: 16777215     # XML content (MEDIUMTEXT)
  t.string :content_hash                    # MD5 hash for deduplication
  t.integer :size_bytes                     # Size for monitoring
  t.string :source_url                      # API URL used to fetch
  t.datetime :fetched_at                    # When we fetched it
  t.timestamps
end

# Indexes
add_index :snapshots, [:title, :snapshot_date, :part],
          unique: true, name: "index_snapshots_uniqueness"
add_index :snapshots, :snapshot_date
add_index :snapshots, :content_hash
```

**Validations:**
```ruby
validates :title, :snapshot_date, :xml_content, presence: true
validates :snapshot_date, uniqueness: { scope: [:title, :part] }
```

**Methods:**
```ruby
# Check if snapshot exists for date
def self.exists_for?(title:, date:, part: nil)
  where(title: title, snapshot_date: date, part: part).exists?
end

# Get closest snapshot on or before date
def self.closest_to(title:, date:, part: nil)
  where(title: title, part: part)
    .where("snapshot_date <= ?", date)
    .order(snapshot_date: :desc)
    .first
end
```

**Storage Considerations:**
- MEDIUMTEXT in MySQL (16MB max per row)
- TEXT in PostgreSQL (1GB max per row)
- SQLite (unlimited TEXT size)
- Estimated size: 100KB - 5MB per snapshot
- Compression recommended for production

### Section

**Purpose:** Parsed section-level content with temporal validity

**Schema:**
```ruby
create_table :sections do |t|
  t.string :title, null: false              # Title number
  t.string :chapter                         # Chapter number/letter
  t.string :part, null: false               # Part number
  t.string :subpart                         # Subpart letter
  t.string :section_number, null: false     # Section number (e.g., "1.1")
  t.string :identifier, null: false         # Full identifier (e.g., "§ 1.1")
  t.string :subject                         # Section subject/title
  t.text :content                           # Full section text
  t.date :valid_from, null: false          # When this version became effective
  t.date :valid_to                          # When this version was superseded (null = current)
  t.boolean :removed, default: false        # If section was removed
  t.references :snapshot, foreign_key: true # Source snapshot
  t.timestamps
end

# Indexes
add_index :sections, [:title, :part, :section_number]
add_index :sections, :valid_from
add_index :sections, :valid_to
add_index :sections, [:title, :section_number, :valid_from, :valid_to],
          name: "index_sections_temporal"
add_index :sections, :identifier
```

**Scopes:**
```ruby
scope :valid_on, ->(date) {
  where("valid_from <= ?", date)
    .where("valid_to IS NULL OR valid_to > ?", date)
}

scope :by_title, ->(title) { where(title: title) }
scope :by_part, ->(part) { where(part: part) }
scope :active, -> { where(removed: false) }
scope :removed, -> { where(removed: true) }
```

**Methods:**
```ruby
def current?
  valid_to.nil?
end

def active_on?(date)
  valid_from <= date && (valid_to.nil? || valid_to > date)
end
```

### Change (Optional - Future Enhancement)

**Purpose:** Track specific changes between versions

**Schema:**
```ruby
create_table :changes do |t|
  t.references :section, foreign_key: true
  t.string :change_type                     # added, modified, removed
  t.date :change_date, null: false
  t.text :before_content                    # Previous content
  t.text :after_content                     # New content
  t.text :diff                              # Diff output
  t.string :amendment_reference             # Federal Register citation
  t.timestamps
end

add_index :changes, [:section_id, :change_date]
add_index :changes, :change_date
add_index :changes, :change_type
```

**Usage:**
- Generate change reports
- Track regulation evolution
- Compliance monitoring

## Relationships

```
ContentVersion
  └─ (1:N) Snapshot [via title + date]
       └─ (1:N) Section

Change
  └─ (N:1) Section
```

## Data Flow

### Phase 1: Metadata Collection (✓ Complete)
```
eCFR API (/versions) → VersionScraper → ContentVersion
```

### Phase 2: Snapshot Collection
```
ContentVersion (distinct dates) → ContentScraper → Snapshot
```

**Strategy:**
```ruby
# Identify all unique snapshot dates needed
dates = ContentVersion
  .select(:title, :date)
  .distinct
  .group_by(&:title)

# For each title/date combination
dates.each do |title, versions|
  versions.each do |version|
    # Fetch snapshot if not already stored
    unless Snapshot.exists_for?(title: title, date: version.date)
      xml = EcfrClient.fetch_full_xml(title: title, date: version.date)
      Snapshot.create!(
        title: title,
        snapshot_date: version.date,
        xml_content: xml,
        source_url: "...",
        fetched_at: Time.current
      )
    end
  end
end
```

### Phase 3: Content Parsing
```
Snapshot (XML) → XmlParser → Section
```

**Strategy:**
```ruby
Snapshot.find_each do |snapshot|
  parser = XmlParser.new(snapshot.xml_content)

  parser.sections.each do |section_data|
    Section.create!(
      title: snapshot.title,
      snapshot: snapshot,
      valid_from: snapshot.snapshot_date,
      **section_data
    )
  end
end
```

### Phase 4: Temporal Linking
```
Section → Update valid_to dates based on next version
```

**Strategy:**
```ruby
# For each section identifier, order by valid_from
Section.select(:identifier).distinct.each do |identifier|
  versions = Section.where(identifier: identifier)
    .order(:valid_from)

  versions.each_cons(2) do |current, next_version|
    current.update!(valid_to: next_version.valid_from)
  end
end
```

## Query Patterns

### Point-in-Time Query
```ruby
# Get all sections valid on specific date
sections = Section
  .by_title("1")
  .valid_on(Date.parse("2020-01-01"))

# Get specific section on specific date
section = Section
  .where(identifier: "§ 1.1")
  .valid_on(Date.parse("2020-01-01"))
  .first
```

### Change Detection
```ruby
# Find all sections that changed between two dates
start_sections = Section.valid_on(start_date).pluck(:identifier)
end_sections = Section.valid_on(end_date).pluck(:identifier)

added = end_sections - start_sections
removed = start_sections - end_sections
```

### Removed Section Recovery
```ruby
# Find removed sections
removed = ContentVersion.where(removed: true)

# Get content before removal
removed.each do |cv|
  section = Section
    .where(identifier: cv.identifier)
    .where("valid_from < ?", cv.date)
    .order(valid_from: :desc)
    .first
end
```

## Storage Estimates

### ContentVersion (Current)
- Records: 3,783 (Titles 1-3)
- Projected (all 50 titles): ~100,000 records
- Size: ~10MB

### Snapshot
- Estimated snapshots needed: ~20,000 (all titles, all change dates)
- Average size per snapshot: 1-2MB
- Total storage: 20-40GB uncompressed
- With compression: 5-10GB

### Section
- Estimated sections: ~500,000 (all versions across all titles)
- Average size per section: 2KB
- Total storage: ~1GB

### Total Database Size
- Uncompressed: 25-50GB
- Compressed: 10-15GB
- **Recommendation:** PostgreSQL for production

## Migration Path

### Current State
- SQLite with ContentVersion table
- 3,783 metadata records

### Recommended Migration
1. Keep SQLite for development
2. Add Snapshot and Section models
3. Test with Titles 1-3
4. Migrate to PostgreSQL before scaling to all 50 titles
5. Consider partitioning Snapshots table by title or date range

## Optimization Strategies

### Indexing
- Composite indexes on temporal queries
- Partial indexes on current versions only
- GIN indexes on content for full-text search (PostgreSQL)

### Caching
- Cache frequently accessed snapshots
- Materialize views for common date queries
- Redis for API response caching

### Partitioning
- Partition Snapshots by title (50 partitions)
- Partition Sections by date range (yearly)
- Improves query performance and maintenance

### Archival
- Move old snapshots to cold storage after N months
- Keep parsed Sections in hot storage
- Regenerate from XML if needed
