# eCFR API Research Findings

## Official API Documentation

- **Base URL:** `https://www.ecfr.gov/api/`
- **Documentation:** https://www.ecfr.gov/developers/documentation/api/v1
- **Interactive Docs:** https://www.ecfr.gov/reader-aids/ecfr-developer-resources/rest-api-interactive-documentation
- **Authentication:** None required (public API)

## Available API Endpoints

### 1. Versioner API (`/api/versioner/v1/`)

#### `/versions/title-{title}.json`
**Purpose:** List all content versions for a title

**Example:**
```
GET https://www.ecfr.gov/api/versioner/v1/versions/title-1.json
```

**Response Structure:**
```json
{
  "meta": {
    "title": "1",
    "result_count": "421",
    "latest_amendment_date": "2022-12-29",
    "latest_issue_date": "2023-04-10"
  },
  "content_versions": [
    {
      "date": "2015-12-18",
      "amendment_date": "2015-12-18",
      "issue_date": "2016-01-08",
      "identifier": "1.1",
      "name": "§ 1.1   Definitions.",
      "part": "1",
      "subpart": null,
      "title": "1",
      "type": "section",
      "substantive": true,
      "removed": false
    }
  ]
}
```

**Key Fields:**
- `date` - Effective date of the version
- `amendment_date` - When regulation was amended
- `issue_date` - Federal Register publication date
- `removed` - Boolean indicating if section was repealed
- `substantive` - Boolean for substantive changes

**Usage:** Index of all versions; identifies what existed when

#### `/structure/{date}/title-{title}.json`
**Purpose:** Get regulatory hierarchy for a specific date

**Example:**
```
GET https://www.ecfr.gov/api/versioner/v1/structure/2022-01-01/title-1.json
```

**Response:** Hierarchical structure (title → chapter → part → section)

**Usage:** Understand organization before fetching content

#### `/full/{date}/title-{title}.xml`
**Purpose:** Get complete XML content for a specific date

**Example:**
```
GET https://www.ecfr.gov/api/versioner/v1/full/2022-08-04/title-14.xml
GET https://www.ecfr.gov/api/versioner/v1/full/2022-08-04/title-14.xml?part=135
```

**Query Parameters:**
- `part={N}` - Filter by specific part
- `chapter={N}` - Filter by specific chapter
- `subpart={X}` - Filter by specific subpart

**Response:** Full XML content

**Important Notes:**
- Returns 404 for content that didn't exist on that date
- Large titles (e.g., Title 40) may timeout - use part parameter
- True point-in-time snapshots (preserves removed content)

**Usage:** Primary endpoint for historical content retrieval

### 2. Admin API (`/api/admin/v1/`)

#### `/agencies.json`
**Purpose:** List all agencies in the CFR

**Example:**
```
GET https://www.ecfr.gov/api/admin/v1/agencies.json
```

**Usage:** Reference for agency structure

### 3. Search API

**Purpose:** Full-text search across CFR

**Features:**
- Keyword search
- Date filtering
- Hierarchical result distribution

## Historical Data Availability

### eCFR Point-in-Time System
- **Start Date:** January 2017
- **Coverage:** Complete snapshots from January 2017 to present
- **Update Frequency:** Daily
- **Format:** XML and JSON via API

### GovInfo Bulk Downloads
- **URL:** https://www.govinfo.gov/bulkdata/ECFR
- **Coverage:** Current snapshots only (NOT historical)
- **Format:** XML
- **Note:** Despite XML being available since 2015, historical versions are not retained

### Pre-2017 Historical Data
- **GitHub Archive:** https://github.com/AlextheYounga/ecfr
- **Coverage:** 2002 - Present
- **Format:** Markdown
- **Status:** Community-maintained

## Handling Removed Sections

### Discovery Process

1. **Identify removed sections:**
   ```ruby
   ContentVersion.where(removed: true)
   ```

2. **Find removal date:**
   ```ruby
   section = ContentVersion.find_by(identifier: "455.1", removed: true)
   section.date # "2017-10-20"
   ```

3. **Fetch content before removal:**
   ```
   GET /api/versioner/v1/full/2017-09-01/title-1.xml?part=455
   ```

### Verified Examples

#### Parts 455 & 456 (National Capital Planning Commission)
- **Status:** Removed October 20, 2017
- **Accessible:** Via `/full/2017-09-01/title-1.xml?part=455`
- **Not accessible:** Via `/full/2017-10-21/title-1.xml?part=455` (404)

#### Part 10 Subpart B (sections 10.10-10.13)
- **Status:** Removed December 29, 2022
- **Accessible:** Via `/full/2020-01-01/title-1.xml?part=10`
- **Not accessible:** In current snapshots (shows "[Reserved]")

### Key Insight

The API provides **true point-in-time snapshots**. Content that existed on a specific date is accessible via the `/full/{date}/` endpoint, even if it was later removed.

## XML Structure

### Document Hierarchy
```xml
<DIV>
  <PART>
    <SECTION>
      <SECTNO>§ 1.1</SECTNO>
      <SUBJECT>Definitions.</SUBJECT>
      <P>Content here...</P>
    </SECTION>
  </PART>
</DIV>
```

### Parsing Requirements
- Install Nokogiri gem for XML parsing
- Handle hierarchical structure (title → chapter → part → section)
- Extract section numbers, subjects, and paragraph content
- Preserve formatting and structure

## Rate Limiting and Best Practices

### Observed Behavior
- No documented rate limits
- Large requests (full titles) may timeout
- Use part parameter to fetch in chunks

### Recommendations
1. Fetch incrementally (by part, not entire titles)
2. Add delays between requests (be a good citizen)
3. Cache responses locally
4. Handle 404s gracefully (expected for non-existent content)
5. Retry on timeouts with exponential backoff

## Data Quality Notes

### Unique Constraint Requirements
- Initially used: `[title, part, identifier, date]`
- **Problem:** Some versions differ only in `issue_date`
- **Solution:** Use `[title, part, identifier, date, issue_date]`
- **Result:** 421 unique versions for Title 1 (matches API count)

### Metadata vs Content
- `/versions/` endpoint: Metadata only (what/when)
- `/full/` endpoint: Actual content (text)
- Both required for complete historical analysis

## Bulk Data Alternative

### GovInfo XML Downloads
```
https://www.govinfo.gov/bulkdata/ECFR/title-{N}/ECFR-title{N}.xml
```

**Limitations:**
- Current version only
- Not useful for historical analysis
- Better suited for snapshot-in-time needs

### User Guide
https://github.com/usgpo/bulk-data/blob/main/ECFR-XML-User-Guide.md

## Legal Status Note

eCFR (XML/JSON/API) is **not the official legal edition**. Only PDF and text versions on FDsys/GovInfo have legal status. The eCFR is an editorial compilation for convenience.

## Summary for Implementation

### What We Can Do
✓ Get complete version history from 2017 onwards
✓ Fetch full text for any date from 2017 onwards
✓ Access removed section content via historical snapshots
✓ Track when sections were added/modified/removed
✓ Build point-in-time views of entire CFR

### What We Cannot Do
✗ Access official data before January 2017 (need GitHub archive)
✗ Get real-time updates (daily granularity only)
✗ Fetch entire large titles without timeouts (must use part parameter)

### Recommended Workflow
1. Scrape `/versions/` for all titles (metadata index) ✓ Done
2. Identify unique dates when content changed
3. Fetch `/full/{date}/title-{N}.xml` for each change date
4. Parse and store XML content
5. Build temporal queries on stored data
