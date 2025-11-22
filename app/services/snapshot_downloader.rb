class SnapshotDownloader
  attr_reader :client

  def initialize(client: EcfrClient.new)
    @client = client
  end

  def download_title(title, sample: true, sample_strategy: :quarterly)
    # Get all unique issue_dates for this title (issue_date is what the /full/ API uses)
    all_dates = ContentVersion
      .where(title: title)
      .select(:issue_date)
      .distinct
      .order(:issue_date)
      .pluck(:issue_date)
      .compact # Remove any nil issue_dates

    # If sampling, select snapshots based on strategy
    dates = if sample
      case sample_strategy
      when :yearly
        sample_yearly(all_dates)
      when :quarterly
        sample_quarterly(all_dates)
      else
        all_dates
      end
    else
      all_dates
    end

    if sample
      Rails.logger.info "Found #{all_dates.count} total dates for Title #{title}, sampling #{dates.count} #{sample_strategy} snapshots"
    else
      Rails.logger.info "Found #{dates.count} unique dates for Title #{title}"
    end

    successful = 0
    skipped = 0
    failed = 0

    dates.each_with_index do |date, index|
      puts "  [#{index + 1}/#{dates.count}] Downloading #{date}..." if index % 5 == 0 || index == 0

      result = download_snapshot(title: title, date: date)

      case result[:status]
      when :success
        successful += 1
        puts "    ✓ #{date} downloaded"
      when :skipped
        skipped += 1
      when :failed
        failed += 1
        puts "    ✗ #{date} failed: #{result[:error]}"
      end

      # Progress indicator every 10
      if (index + 1) % 10 == 0
        puts "  Progress: #{index + 1}/#{dates.count} (#{successful} downloaded, #{skipped} skipped, #{failed} failed)"
        Rails.logger.info "Progress: #{index + 1}/#{dates.count} dates processed"
      end

      # Be nice to the API
      sleep(0.5) if result[:status] == :success
    end

    {
      title: title,
      total_dates: dates.count,
      successful: successful,
      skipped: skipped,
      failed: failed
    }
  end

  def download_snapshot(title:, date:)
    # Skip if already downloaded
    if Snapshot.exists_for?(title: title, date: date)
      Rails.logger.debug "Skipping Title #{title}, #{date} (already exists)"
      return {status: :skipped}
    end

    begin
      # Try to fetch full title
      xml = @client.fetch_full_xml(title: title, date: date)

      if xml
        save_snapshot(title: title, date: date, xml: xml)
        Rails.logger.info "✓ Downloaded Title #{title}, #{date} (#{format_bytes(xml.bytesize)})"
        {status: :success}
      else
        # TODO: Write to failures table
      end
    rescue EcfrClient::RequestError => e
      # If timeout, try downloading by parts
      if e.message.include?("timeout") || e.message.include?("504")
        Rails.logger.error "✗ Failed to download Title #{title}, #{date}: #{error_msg}"
        # TODO: Write to failures table

      else
        error_msg = e.message
        {status: :failed, error: error_msg}
        # TODO: Write to failures table

      end
    rescue => e
      error_msg = e.message
      Rails.logger.error "✗ Unexpected error downloading Title #{title}, #{date}: #{error_msg}"
      {status: :failed, error: error_msg}
    end
  end

  def save_snapshot(title:, date:, xml:, part: nil)
    Snapshot.create!(
      title: title,
      snapshot_date: date,
      part: part,
      xml_content: xml,
      size_bytes: xml.bytesize,
      source_url: build_source_url(title, date, part),
      fetched_at: Time.current
    )
  end

  def build_source_url(title, date, part)
    url = "https://www.ecfr.gov/api/versioner/v1/full/#{date}/title-#{title}.xml"
    url += "?part=#{part}" if part
    url
  end

  def format_bytes(bytes)
    if bytes < 1024
      "#{bytes} B"
    elsif bytes < 1024 * 1024
      "#{(bytes / 1024.0).round(1)} KB"
    else
      "#{(bytes / 1024.0 / 1024.0).round(2)} MB"
    end
  end

  def sample_yearly(dates)
    return dates if dates.length <= 10

    # Group dates by year
    by_year = dates.group_by(&:year)

    # Take the first date from each year
    sampled = by_year.values.map(&:first).sort

    # Always include the first and last dates
    sampled.unshift(dates.first) unless sampled.include?(dates.first)
    sampled << dates.last unless sampled.include?(dates.last)

    sampled.uniq.sort
  end

  def sample_quarterly(dates)
    return dates if dates.length <= 32

    # Group dates by year and quarter
    by_quarter = dates.group_by do |date|
      year = date.year
      quarter = (date.month - 1) / 3 + 1
      "#{year}-Q#{quarter}"
    end

    # Take the first date from each quarter
    sampled = by_quarter.values.map(&:first).sort

    # Always include the first and last dates
    sampled.unshift(dates.first) unless sampled.include?(dates.first)
    sampled << dates.last unless sampled.include?(dates.last)

    sampled.uniq.sort
  end
end
