class ChapterSnapshotDownloader
  attr_reader :client

  def initialize(client: EcfrClient.new)
    @client = client
  end

  # Download a title by chapters (fallback when full title times out)
  def download_title_by_chapters(title:, date:)
    # First, get the structure to find all chapters
    structure = @client.fetch_structure(title: title, date: date)

    unless structure && structure["children"]
      Rails.logger.error "Could not fetch structure for Title #{title}, #{date}"
      return { status: :failed, error: "No structure data" }
    end

    # Extract chapter numbers from structure
    chapters = extract_chapters(structure["children"])

    if chapters.empty?
      Rails.logger.warn "No chapters found in structure for Title #{title}, #{date}"
      return { status: :failed, error: "No chapters found" }
    end

    Rails.logger.info "Downloading Title #{title}, #{date} in #{chapters.count} chapters..."

    successful_chapters = 0
    failed_chapters = []

    chapters.each do |chapter|
      # Check if already downloaded
      if ChapterSnapshot.exists_for?(title: title, date: date, chapter: chapter)
        Rails.logger.debug "Skipping Chapter #{chapter} (already exists)"
        next
      end

      begin
        xml = @client.fetch_full_xml(title: title, date: date, chapter: chapter)

        if xml
          save_chapter_snapshot(title: title, date: date, chapter: chapter, xml: xml)
          Rails.logger.info "  ✓ Downloaded Chapter #{chapter} (#{format_bytes(xml.bytesize)})"
          successful_chapters += 1
          sleep(0.5) # Be nice to the API
        else
          Rails.logger.warn "  ✗ Chapter #{chapter} returned 404"
          failed_chapters << chapter
        end
      rescue => e
        Rails.logger.error "  ✗ Failed to download Chapter #{chapter}: #{e.message}"
        failed_chapters << chapter
      end
    end

    if successful_chapters > 0
      { status: :success, chapters: successful_chapters }
    else
      { status: :failed, error: "All #{chapters.count} chapters failed" }
    end
  end

  private

  def extract_chapters(children)
    chapters = []

    children.each do |child|
      # Chapters are usually identified by type "chapter" or have a chapter identifier
      if child["type"] == "chapter" || child["identifier"]&.match?(/^[IVX]+$/)
        # Roman numeral = chapter identifier
        chapters << child["identifier"]
      end

      # Recursively check children
      if child["children"]
        chapters.concat(extract_chapters(child["children"]))
      end
    end

    chapters.uniq
  end

  def save_chapter_snapshot(title:, date:, chapter:, xml:)
    ChapterSnapshot.create!(
      title: title,
      snapshot_date: date,
      chapter: chapter,
      xml_content: xml,
      size_bytes: xml.bytesize,
      source_url: build_chapter_url(title, date, chapter),
      fetched_at: Time.current
    )
  end

  def build_chapter_url(title, date, chapter)
    "https://www.ecfr.gov/api/versioner/v1/full/#{date}/title-#{title}.xml?chapter=#{chapter}"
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
