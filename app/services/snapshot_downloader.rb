class SnapshotDownloader
  attr_reader :client

  def initialize(client: EcfrClient.new)
    @client = client
  end

  def download_title(title)
    # Get all unique dates for this title
    dates = ContentVersion
      .where(title: title)
      .select(:date)
      .distinct
      .order(:date)
      .pluck(:date)

    Rails.logger.info "Found #{dates.count} unique dates for Title #{title}"

    successful = 0
    skipped = 0
    failed = 0

    dates.each_with_index do |date, index|
      puts "  [#{index + 1}/#{dates.count}] Downloading #{date}..." if index % 5 == 0 || index == 0

      result = download_snapshot(title: title, date: date)

      case result
      when :success
        successful += 1
        puts "    ✓ #{date} downloaded"
      when :skipped
        skipped += 1
      when :failed
        failed += 1
        puts "    ✗ #{date} failed"
      end

      # Progress indicator every 10
      if (index + 1) % 10 == 0
        puts "  Progress: #{index + 1}/#{dates.count} (#{successful} downloaded, #{skipped} skipped, #{failed} failed)"
        Rails.logger.info "Progress: #{index + 1}/#{dates.count} dates processed"
      end

      # Be nice to the API
      sleep(0.5) if result == :success
    end

    {
      title: title,
      total_dates: dates.count,
      successful: successful,
      skipped: skipped,
      failed: failed
    }
  end

  private

  def download_snapshot(title:, date:)
    # Skip if already downloaded
    if Snapshot.exists_for?(title: title, date: date)
      Rails.logger.debug "Skipping Title #{title}, #{date} (already exists)"
      return :skipped
    end

    begin
      # Try to fetch full title
      xml = @client.fetch_full_xml(title: title, date: date)

      if xml
        save_snapshot(title: title, date: date, xml: xml)
        Rails.logger.info "✓ Downloaded Title #{title}, #{date} (#{format_bytes(xml.bytesize)})"
        :success
      else
        Rails.logger.warn "✗ Title #{title}, #{date} returned 404 (may not have existed)"
        :failed
      end

    rescue EcfrClient::RequestError => e
      # If timeout, try downloading by parts
      if e.message.include?("timeout") || e.message.include?("504")
        Rails.logger.warn "Timeout for Title #{title}, #{date}. Trying part-by-part download..."
        download_by_parts(title: title, date: date)
      else
        Rails.logger.error "✗ Failed to download Title #{title}, #{date}: #{e.message}"
        :failed
      end
    rescue => e
      Rails.logger.error "✗ Unexpected error downloading Title #{title}, #{date}: #{e.message}"
      :failed
    end
  end

  def download_by_parts(title:, date:)
    # Get parts that existed on this date
    parts = ContentVersion
      .where(title: title, date: date)
      .select(:part)
      .distinct
      .pluck(:part)
      .compact

    if parts.empty?
      Rails.logger.error "No parts found for Title #{title}, #{date}"
      return :failed
    end

    Rails.logger.info "Downloading Title #{title}, #{date} in #{parts.count} parts..."

    successful_parts = 0

    parts.each do |part|
      next if Snapshot.exists_for?(title: title, date: date, part: part)

      begin
        xml = @client.fetch_full_xml(title: title, date: date, part: part)

        if xml
          save_snapshot(title: title, date: date, part: part, xml: xml)
          Rails.logger.info "  ✓ Downloaded Part #{part} (#{format_bytes(xml.bytesize)})"
          successful_parts += 1
          sleep(0.3) # Shorter delay between parts
        else
          Rails.logger.warn "  ✗ Part #{part} returned 404"
        end
      rescue => e
        Rails.logger.error "  ✗ Failed to download Part #{part}: #{e.message}"
      end
    end

    successful_parts > 0 ? :success : :failed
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
end
