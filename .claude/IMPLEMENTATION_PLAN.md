# Implementation Plan - Point-in-Time eCFR Analyzer

## Project Goal

Build a Rails application that allows point-in-time analysis of the entire Electronic Code of Federal Regulations (eCFR), capturing all versions from 2017 onwards including removed sections.

## Current Status

### ✓ Completed (Phase 0)
- [x] Rails 8.0.1 application initialized
- [x] ContentVersion model with proper schema
- [x] EcfrClient service (HTTParty-based)
- [x] VersionScraper service
- [x] Rake task: `scraper:fetch_versions[TITLE]`
- [x] Successfully scraped Titles 1, 2, 3 (3,783 version records)
- [x] Unique constraint includes issue_date (handles duplicates correctly)
- [x] API research completed

### Current Data
- **Title 1:** 421 versions
- **Title 2:** 3,331 versions
- **Title 3:** 31 versions
- **Total:** 3,783 version metadata records

## Implementation Phases

---

## Phase 1: Snapshot Collection System

**Goal:** Fetch and store full XML snapshots for all change dates

### 1.1 Create Snapshot Model

**Tasks:**
- [ ] Generate Snapshot model migration
- [ ] Add validations and scopes
- [ ] Add helper methods (exists_for?, closest_to)
- [ ] Run migration

**Files to create/modify:**
- `db/migrate/YYYYMMDDHHMMSS_create_snapshots.rb`
- `app/models/snapshot.rb`
- `test/models/snapshot_test.rb`

**Migration:**
```ruby
create_table :snapshots do |t|
  t.string :title, null: false
  t.date :snapshot_date, null: false
  t.string :part
  t.text :xml_content, limit: 16777215
  t.string :content_hash
  t.integer :size_bytes
  t.string :source_url
  t.datetime :fetched_at
  t.timestamps
end

add_index :snapshots, [:title, :snapshot_date, :part],
          unique: true, name: "index_snapshots_uniqueness"
add_index :snapshots, :snapshot_date
add_index :snapshots, :content_hash
```

### 1.2 Enhance EcfrClient

**Tasks:**
- [ ] Add `fetch_full_xml(title:, date:, part: nil)` method
- [ ] Add `fetch_structure(title:, date:)` method
- [ ] Handle 404s gracefully (expected for removed content)
- [ ] Add retry logic for large requests
- [ ] Test with known good dates

**Files to modify:**
- `app/services/ecfr_client.rb`
- `test/services/ecfr_client_test.rb`

**Example methods:**
```ruby
def fetch_full_xml(title:, date:, part: nil)
  endpoint = "/full/#{date}/title-#{title}.xml"
  endpoint += "?part=#{part}" if part

  response = make_request_with_retry(endpoint)
  response.body
rescue EcfrClient::RequestError => e
  # 404 is expected for content that didn't exist
  raise unless e.message.include?("404")
  nil
end

def fetch_structure(title:, date:)
  endpoint = "/structure/#{date}/title-#{title}.json"
  response = make_request_with_retry(endpoint)
  parse_response(response)
end
```

### 1.3 Create SnapshotScraper Service

**Tasks:**
- [ ] Create SnapshotScraper service class
- [ ] Identify unique dates needing snapshots
- [ ] Fetch XML for each title/date combination
- [ ] Store in Snapshot model with metadata
- [ ] Handle large titles by fetching per-part
- [ ] Log progress and errors
- [ ] Add tests

**Files to create:**
- `app/services/snapshot_scraper.rb`
- `test/services/snapshot_scraper_test.rb`

**Algorithm:**
```ruby
class SnapshotScraper
  def scrape_title(title:)
    # Get all unique dates for this title
    dates = ContentVersion
      .where(title: title)
      .select(:date)
      .distinct
      .pluck(:date)
      .sort

    dates.each do |date|
      next if Snapshot.exists_for?(title: title, date: date)

      # Fetch full XML
      xml = fetch_with_retry(title: title, date: date)

      # Store snapshot
      Snapshot.create!(
        title: title,
        snapshot_date: date,
        xml_content: xml,
        content_hash: Digest::MD5.hexdigest(xml),
        size_bytes: xml.bytesize,
        source_url: build_url(title, date),
        fetched_at: Time.current
      )
    end
  end

  private

  def fetch_with_retry(title:, date:)
    # Try full title first
    xml = @client.fetch_full_xml(title: title, date: date)
    return xml if xml

    # If timeout, fetch by parts
    fetch_by_parts(title: title, date: date)
  end
end
```

### 1.4 Create Rake Tasks

**Tasks:**
- [ ] Add `scraper:fetch_snapshots[TITLE]` task
- [ ] Add `scraper:fetch_all_snapshots` task
- [ ] Add progress reporting
- [ ] Add error handling and logging

**Files to modify:**
- `lib/tasks/scraper.rake`

**Tasks to add:**
```ruby
desc "Fetch XML snapshots for a specific title"
task :fetch_snapshots, [:title] => :environment do |t, args|
  title = args[:title] || raise("Title required")

  scraper = SnapshotScraper.new
  scraper.scrape_title(title: title)
end

desc "Fetch XML snapshots for all titles"
task fetch_all_snapshots: :environment do
  (1..50).each do |title|
    puts "Fetching snapshots for Title #{title}..."
    scraper = SnapshotScraper.new
    scraper.scrape_title(title: title.to_s)
  end
end
```

**Estimated Completion:** 1-2 days

---

## Phase 2: XML Parsing System

**Goal:** Parse XML snapshots into structured Section records

### 2.1 Add Nokogiri Gem

**Tasks:**
- [ ] Add `gem "nokogiri"` to Gemfile
- [ ] Run `bundle install`

### 2.2 Create Section Model

**Tasks:**
- [ ] Generate Section model migration
- [ ] Add validations and scopes
- [ ] Add temporal query methods
- [ ] Run migration

**Files to create:**
- `db/migrate/YYYYMMDDHHMMSS_create_sections.rb`
- `app/models/section.rb`
- `test/models/section_test.rb`

**Migration:**
```ruby
create_table :sections do |t|
  t.string :title, null: false
  t.string :chapter
  t.string :part, null: false
  t.string :subpart
  t.string :section_number, null: false
  t.string :identifier, null: false
  t.string :subject
  t.text :content
  t.date :valid_from, null: false
  t.date :valid_to
  t.boolean :removed, default: false
  t.references :snapshot, foreign_key: true
  t.timestamps
end

add_index :sections, [:title, :part, :section_number]
add_index :sections, :valid_from
add_index :sections, :valid_to
add_index :sections, [:title, :section_number, :valid_from, :valid_to],
          name: "index_sections_temporal"
```

### 2.3 Create XmlParser Service

**Tasks:**
- [ ] Create XmlParser service class
- [ ] Parse eCFR XML structure
- [ ] Extract sections with hierarchical context
- [ ] Handle different XML structures
- [ ] Add comprehensive tests

**Files to create:**
- `app/services/xml_parser.rb`
- `test/services/xml_parser_test.rb`
- `test/fixtures/files/sample_ecfr.xml` (test fixture)

**Example structure:**
```ruby
class XmlParser
  def initialize(xml_content)
    @doc = Nokogiri::XML(xml_content)
  end

  def sections
    @doc.xpath("//SECTION").map do |section_node|
      {
        section_number: extract_section_number(section_node),
        identifier: extract_identifier(section_node),
        subject: extract_subject(section_node),
        content: extract_content(section_node),
        chapter: extract_chapter(section_node),
        part: extract_part(section_node),
        subpart: extract_subpart(section_node)
      }
    end
  end

  private

  def extract_section_number(node)
    sectno = node.at_xpath("SECTNO")
    sectno&.text&.gsub(/§\s*/, "")&.strip
  end

  def extract_content(node)
    # Get all paragraph content
    node.xpath(".//P").map(&:text).join("\n\n")
  end
end
```

### 2.4 Create SectionBuilder Service

**Tasks:**
- [ ] Create SectionBuilder service class
- [ ] Parse snapshots and create Section records
- [ ] Link sections to snapshots
- [ ] Handle temporal versioning (valid_from/valid_to)
- [ ] Batch processing for efficiency
- [ ] Add tests

**Files to create:**
- `app/services/section_builder.rb`
- `test/services/section_builder_test.rb`

**Algorithm:**
```ruby
class SectionBuilder
  def build_from_snapshot(snapshot)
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

  def update_temporal_links
    # For each unique section identifier
    Section.select(:identifier).distinct.each do |record|
      versions = Section.where(identifier: record.identifier)
        .order(:valid_from)

      # Set valid_to based on next version
      versions.each_cons(2) do |current, next_version|
        current.update!(valid_to: next_version.valid_from)
      end
    end
  end
end
```

### 2.5 Create Rake Tasks

**Tasks:**
- [ ] Add `scraper:parse_snapshots[TITLE]` task
- [ ] Add `scraper:parse_all_snapshots` task
- [ ] Add progress reporting

**Files to modify:**
- `lib/tasks/scraper.rake`

**Estimated Completion:** 2-3 days

---

## Phase 3: Point-in-Time Query System

**Goal:** Enable efficient querying of CFR at any point in time

### 3.1 Create PointInTimeQuery Service

**Tasks:**
- [ ] Create PointInTimeQuery service class
- [ ] Implement section lookup by date
- [ ] Implement part/title lookup by date
- [ ] Implement change detection between dates
- [ ] Add caching for common queries
- [ ] Add tests

**Files to create:**
- `app/services/point_in_time_query.rb`
- `test/services/point_in_time_query_test.rb`

**Example API:**
```ruby
class PointInTimeQuery
  def initialize(date)
    @date = date
  end

  def section(identifier)
    Section
      .where(identifier: identifier)
      .valid_on(@date)
      .first
  end

  def part(title:, part:)
    Section
      .where(title: title, part: part)
      .valid_on(@date)
  end

  def title(title)
    Section
      .where(title: title)
      .valid_on(@date)
  end

  def changes_since(previous_date)
    previous_query = self.class.new(previous_date)

    current_ids = title(@title).pluck(:identifier)
    previous_ids = previous_query.title(@title).pluck(:identifier)

    {
      added: current_ids - previous_ids,
      removed: previous_ids - current_ids,
      modified: detect_modifications(current_ids & previous_ids, previous_query)
    }
  end
end
```

### 3.2 Add Model Enhancements

**Tasks:**
- [ ] Add scopes to Section model for common queries
- [ ] Add convenience methods
- [ ] Optimize indexes based on query patterns

**Example scopes:**
```ruby
# app/models/section.rb
scope :valid_on, ->(date) {
  where("valid_from <= ?", date)
    .where("valid_to IS NULL OR valid_to > ?", date)
}

scope :changed_between, ->(start_date, end_date) {
  where("valid_from >= ? AND valid_from <= ?", start_date, end_date)
}

scope :removed_between, ->(start_date, end_date) {
  where(removed: true)
    .where("valid_from >= ? AND valid_from <= ?", start_date, end_date)
}
```

### 3.3 Create Rails Console Helpers

**Tasks:**
- [ ] Create helper module for console queries
- [ ] Add examples to documentation

**Files to create:**
- `lib/ecfr_query_helpers.rb`

**Example usage:**
```ruby
# In rails console
pit = PointInTimeQuery.new(Date.parse("2020-01-01"))
section = pit.section("§ 1.1")
puts section.content

# Show changes
changes = pit.changes_since(Date.parse("2019-01-01"))
puts "Added: #{changes[:added].count}"
puts "Removed: #{changes[:removed].count}"
```

**Estimated Completion:** 1-2 days

---

## Phase 4: Removed Content Recovery

**Goal:** Specifically handle removed sections and preserve their content

### 4.1 Create RemovedContentScraper

**Tasks:**
- [ ] Create RemovedContentScraper service
- [ ] Query for removed sections from ContentVersion
- [ ] Fetch historical snapshots before removal
- [ ] Store with proper temporal markers
- [ ] Add tests

**Files to create:**
- `app/services/removed_content_scraper.rb`
- `test/services/removed_content_scraper_test.rb`

**Algorithm:**
```ruby
class RemovedContentScraper
  def scrape_removed_sections(title:)
    removed_versions = ContentVersion
      .where(title: title, removed: true)

    removed_versions.each do |cv|
      # Find a date before removal
      fetch_date = cv.date - 1.day

      # Skip if we already have a snapshot
      next if Snapshot.exists_for?(title: title, date: fetch_date, part: cv.part)

      # Fetch the snapshot
      xml = @client.fetch_full_xml(
        title: title,
        date: fetch_date,
        part: cv.part
      )

      next unless xml # 404 means didn't exist

      # Store snapshot
      Snapshot.create!(
        title: title,
        snapshot_date: fetch_date,
        part: cv.part,
        xml_content: xml,
        fetched_at: Time.current
      )
    end
  end
end
```

### 4.2 Create Rake Task

**Tasks:**
- [ ] Add `scraper:recover_removed_content[TITLE]` task
- [ ] Add reporting on recovered sections

**Files to modify:**
- `lib/tasks/scraper.rake`

**Estimated Completion:** 1 day

---

## Phase 5: Full CFR Collection

**Goal:** Scrape all 50 titles completely

### 5.1 Optimize for Large Titles

**Tasks:**
- [ ] Identify large titles (40, 26, 29, etc.)
- [ ] Implement part-by-part fetching strategy
- [ ] Add rate limiting between requests
- [ ] Handle timeouts gracefully

### 5.2 Background Job Processing

**Tasks:**
- [ ] Create background jobs for scraping
- [ ] Use Solid Queue for job management
- [ ] Add job monitoring and error handling

**Files to create:**
- `app/jobs/snapshot_scraper_job.rb`
- `app/jobs/section_builder_job.rb`

### 5.3 Run Full Scrape

**Tasks:**
- [ ] Scrape remaining 47 titles (4-50)
- [ ] Monitor progress and errors
- [ ] Verify data completeness

**Commands:**
```bash
# Scrape all versions metadata
bin/rails scraper:fetch_all_versions

# Scrape all snapshots
bin/rails scraper:fetch_all_snapshots

# Parse all snapshots
bin/rails scraper:parse_all_snapshots

# Recover removed content
bin/rails scraper:recover_all_removed_content
```

**Estimated Completion:** 2-3 days (mostly waiting for API)

---

## Phase 6: Optimization & Production Readiness

**Goal:** Prepare for production use

### 6.1 Database Optimization

**Tasks:**
- [ ] Migrate from SQLite to PostgreSQL
- [ ] Add database partitioning for large tables
- [ ] Optimize indexes based on query patterns
- [ ] Add database connection pooling

### 6.2 Caching Layer

**Tasks:**
- [ ] Implement Redis caching for frequent queries
- [ ] Cache snapshot retrievals
- [ ] Add cache warming strategies

### 6.3 Monitoring & Logging

**Tasks:**
- [ ] Add application monitoring
- [ ] Set up log aggregation
- [ ] Add performance metrics
- [ ] Create dashboards

### 6.4 Documentation

**Tasks:**
- [ ] Write API usage documentation
- [ ] Add code comments
- [ ] Create user guide
- [ ] Document query patterns

**Estimated Completion:** 3-4 days

---

## Future Enhancements (Post-MVP)

### Phase 7: Web UI (Optional)
- [ ] Browse CFR by title/part/section
- [ ] View historical versions
- [ ] Compare versions side-by-side
- [ ] Search functionality

### Phase 8: REST API (Optional)
- [ ] Public API endpoints
- [ ] API authentication
- [ ] Rate limiting
- [ ] API documentation

### Phase 9: Advanced Features (Optional)
- [ ] Diff visualization
- [ ] Change notifications/alerts
- [ ] Export to PDF
- [ ] Full-text search with Elasticsearch
- [ ] Integration with Federal Register API

---

## Success Metrics

### Phase 1-3 (MVP)
- [ ] All 50 titles metadata scraped
- [ ] All snapshots collected (estimated 20,000+)
- [ ] All sections parsed and stored
- [ ] Point-in-time queries working
- [ ] Removed content preserved

### Performance Targets
- [ ] Query response time < 100ms for single section
- [ ] Query response time < 1s for full title on date
- [ ] Database size < 50GB uncompressed
- [ ] Daily update process < 1 hour

### Data Quality
- [ ] 100% of metadata matches API counts
- [ ] All removed sections recoverable
- [ ] No duplicate sections in valid date ranges
- [ ] XML parsing success rate > 99%

---

## Timeline Estimate

| Phase | Estimated Time | Priority |
|-------|---------------|----------|
| Phase 1: Snapshot Collection | 1-2 days | High |
| Phase 2: XML Parsing | 2-3 days | High |
| Phase 3: Query System | 1-2 days | High |
| Phase 4: Removed Content | 1 day | High |
| Phase 5: Full CFR | 2-3 days | High |
| Phase 6: Optimization | 3-4 days | Medium |
| **Total MVP** | **10-15 days** | |

---

## Next Immediate Steps

1. **Create Snapshot model** (Phase 1.1)
2. **Enhance EcfrClient** with fetch_full_xml (Phase 1.2)
3. **Test with Title 1** - fetch snapshots for all 421 dates
4. **Verify data integrity** - ensure snapshots match expected counts
5. **Proceed to parsing** once snapshot collection proven

## Commands Reference

```bash
# Current working commands
bin/rails "scraper:fetch_versions[1]"     # Fetch metadata for Title 1
bin/rails "scraper:list_titles"           # List scraped titles

# To be implemented
bin/rails "scraper:fetch_snapshots[1]"    # Fetch XML snapshots for Title 1
bin/rails "scraper:parse_snapshots[1]"    # Parse XML into sections
bin/rails "scraper:recover_removed_content[1]"  # Get removed section content
```
