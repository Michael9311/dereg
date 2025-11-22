class SnapshotParser
  attr_reader :snapshot

  def initialize(snapshot)
    @snapshot = snapshot
  end

  def parse
    Rails.logger.info "Parsing snapshot #{snapshot.id} for Title #{snapshot.title}, date #{snapshot.snapshot_date}"

    parser = XmlParser.new(snapshot.xml_content, snapshot_date: snapshot.snapshot_date)
    data = parser.parse

    return unless data[:title]

    # Parse in a transaction
    ActiveRecord::Base.transaction do
      title = find_or_create_title(data[:title])
      create_title_version(title, data[:title])

      data[:chapters].each do |chapter_data|
        chapter = find_or_create_chapter(title, chapter_data)
        create_chapter_version(chapter, chapter_data)

        chapter_data[:parts].each do |part_data|
          part = find_or_create_part(chapter, part_data)
          create_part_version(part, part_data)

          # Parse sections
          part_data[:sections].each do |section_data|
            section = find_or_create_section(part, section_data)
            create_section_version(section, section_data)
          end

          # Parse appendixes
          part_data[:appendixes].each do |appendix_data|
            appendix = find_or_create_appendix(part, appendix_data)
            create_appendix_version(appendix, appendix_data)
          end
        end
      end

      # Update snapshot with aggregate word counts
      update_snapshot_word_counts
    end

    Rails.logger.info "✓ Parsed snapshot #{snapshot.id}"
  rescue => e
    Rails.logger.error "✗ Failed to parse snapshot #{snapshot.id}: #{e.message}"
    Rails.logger.error e.backtrace.first(5).join("\n")
    raise
  end

  private

  def find_or_create_title(title_data)
    CfrTitle.find_or_create_by!(number: title_data[:number])
  end

  def create_title_version(title, title_data)
    # Check if version already exists for this date
    existing = title.title_versions.find_by(
      snapshot: snapshot,
      valid_from: snapshot.snapshot_date
    )
    return existing if existing

    title.title_versions.create!(
      snapshot: snapshot,
      name: title_data[:name],
      valid_from: snapshot.snapshot_date
    )
  end

  def find_or_create_chapter(title, chapter_data)
    title.chapters.find_or_create_by!(number: chapter_data[:number])
  end

  def create_chapter_version(chapter, chapter_data)
    existing = chapter.chapter_versions.find_by(
      snapshot: snapshot,
      valid_from: snapshot.snapshot_date
    )
    return existing if existing

    chapter.chapter_versions.create!(
      snapshot: snapshot,
      name: chapter_data[:name],
      valid_from: snapshot.snapshot_date
    )
  end

  def find_or_create_part(chapter, part_data)
    chapter.parts.find_or_create_by!(number: part_data[:number])
  end

  def create_part_version(part, part_data)
    existing = part.part_versions.find_by(
      snapshot: snapshot,
      valid_from: snapshot.snapshot_date
    )
    return existing if existing

    part.part_versions.create!(
      snapshot: snapshot,
      name: part_data[:name],
      valid_from: snapshot.snapshot_date
    )
  end

  def find_or_create_section(part, section_data)
    return nil unless section_data[:number] && section_data[:identifier]

    part.sections.find_or_create_by!(
      number: section_data[:number],
      identifier: section_data[:identifier]
    )
  end

  def create_section_version(section, section_data)
    return unless section

    existing = section.section_versions.find_by(
      snapshot: snapshot,
      valid_from: snapshot.snapshot_date
    )
    return existing if existing

    content = section_data[:content] || ""

    section.section_versions.create!(
      snapshot: snapshot,
      subject: section_data[:subject],
      content: content,
      word_count: compute_word_count(content),
      character_count: compute_character_count(content),
      valid_from: snapshot.snapshot_date,
      removed: false
    )
  end

  def find_or_create_appendix(part, appendix_data)
    return nil unless appendix_data[:letter]

    part.appendixes.find_or_create_by!(letter: appendix_data[:letter])
  end

  def create_appendix_version(appendix, appendix_data)
    return unless appendix

    existing = appendix.appendix_versions.find_by(
      snapshot: snapshot,
      valid_from: snapshot.snapshot_date
    )
    return existing if existing

    appendix.appendix_versions.create!(
      snapshot: snapshot,
      name: appendix_data[:name],
      content: appendix_data[:content],
      valid_from: snapshot.snapshot_date,
      removed: false
    )
  end

  def compute_word_count(text)
    return 0 if text.blank?
    # Split on whitespace and count non-empty strings
    text.split(/\s+/).reject(&:empty?).size
  end

  def compute_character_count(text)
    return 0 if text.blank?
    # Count all characters including whitespace
    text.length
  end

  def update_snapshot_word_counts
    # Sum up all section versions created from this snapshot
    total_words = CfrSectionVersion.where(snapshot: snapshot).sum(:word_count)
    total_chars = CfrSectionVersion.where(snapshot: snapshot).sum(:character_count)

    # Calculate deltas
    previous_snapshot = Snapshot.where(title: snapshot.title)
                                .where("snapshot_date < ?", snapshot.snapshot_date)
                                .order(snapshot_date: :desc)
                                .first

    first_snapshot = Snapshot.where(title: snapshot.title)
                             .order(snapshot_date: :asc)
                             .first

    word_delta_from_previous = if previous_snapshot
                                 total_words - previous_snapshot.word_count
                               else
                                 0 # First snapshot has no previous
                               end

    word_delta_from_first = if first_snapshot && first_snapshot.id != snapshot.id
                             total_words - first_snapshot.word_count
                           else
                             0 # This is the first snapshot
                           end

    char_delta_from_previous = if previous_snapshot
                                total_chars - previous_snapshot.character_count
                              else
                                0
                              end

    char_delta_from_first = if first_snapshot && first_snapshot.id != snapshot.id
                             total_chars - first_snapshot.character_count
                           else
                             0
                           end

    snapshot.update!(
      word_count: total_words,
      character_count: total_chars,
      word_count_delta_from_previous: word_delta_from_previous,
      word_count_delta_from_first: word_delta_from_first,
      character_count_delta_from_previous: char_delta_from_previous,
      character_count_delta_from_first: char_delta_from_first
    )
  end
end
