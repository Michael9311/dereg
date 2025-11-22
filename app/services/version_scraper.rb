class VersionScraper
  attr_reader :title, :client

  def initialize(title:, client: EcfrClient.new)
    @title = title
    @client = client
  end

  def scrape
    Rails.logger.info "Starting scrape for Title #{title}..."

    data = fetch_data
    versions = extract_versions(data)
    persisted_count = persist_versions(versions)

    Rails.logger.info "Scrape complete for Title #{title}. Persisted #{persisted_count} records."

    {
      title: title,
      total_versions: versions.count,
      persisted_count: persisted_count
    }
  rescue EcfrClient::Error => e
    Rails.logger.error "Failed to scrape Title #{title}: #{e.message}"
    raise
  end

  private

  def fetch_data
    client.fetch_versions(title: title)
  end

  def extract_versions(data)
    content_versions = data["content_versions"]

    unless content_versions.is_a?(Array)
      raise EcfrClient::ParseError, "Expected 'content_versions' to be an array"
    end

    content_versions
  end

  def persist_versions(versions)
    persisted = 0

    versions.each_slice(500) do |batch|
      records = batch.map { |version_data| transform_version(version_data) }

      # Use upsert_all to handle duplicates gracefully
      # Note: This requires a unique constraint. For now, we'll use insert_all with on_duplicate: :skip
      result = ContentVersion.insert_all(
        records,
        unique_by: [ :title, :part, :identifier, :date ],
        returning: false
      )

      persisted += batch.size

      Rails.logger.debug "Processed batch of #{batch.size} records (#{persisted} total)"
    end

    persisted
  rescue ActiveRecord::RecordInvalid => e
    Rails.logger.error "Failed to persist versions: #{e.message}"
    raise
  end

  def transform_version(version_data)
    {
      date: parse_date(version_data["date"]),
      amendment_date: parse_date(version_data["amendment_date"]),
      issue_date: parse_date(version_data["issue_date"]),
      identifier: version_data["identifier"],
      name: version_data["name"],
      part: version_data["part"],
      subpart: version_data["subpart"],
      title: version_data["title"],
      version_type: version_data["type"],
      substantive: version_data["substantive"],
      removed: version_data["removed"],
      created_at: Time.current,
      updated_at: Time.current
    }
  end

  def parse_date(date_string)
    return nil if date_string.nil? || date_string.empty?
    Date.parse(date_string)
  rescue ArgumentError => e
    Rails.logger.warn "Failed to parse date '#{date_string}': #{e.message}"
    nil
  end
end
