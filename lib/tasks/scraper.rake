namespace :scraper do
  desc "Fetch eCFR version data for a given title (default: 1)"
  task :fetch_versions, [ :title ] => :environment do |t, args|
    title = args[:title] || "1"

    puts "=" * 60
    puts "eCFR Version Scraper"
    puts "=" * 60
    puts "Fetching data for Title #{title}..."
    puts

    begin
      start_time = Time.current
      scraper = VersionScraper.new(title: title)
      result = scraper.scrape

      elapsed_time = (Time.current - start_time).round(2)

      puts
      puts "✓ Scrape completed successfully!"
      puts
      puts "Summary:"
      puts "  Title:            #{result[:title]}"
      puts "  Versions found:   #{result[:total_versions]}"
      puts "  Records persisted: #{result[:persisted_count]}"
      puts "  Time elapsed:     #{elapsed_time}s"
      puts

      # Display sample statistics
      puts "Database Statistics:"
      total_records = ContentVersion.count
      title_records = ContentVersion.where(title: title).count
      substantive_count = ContentVersion.where(title: title, substantive: true).count
      removed_count = ContentVersion.where(title: title, removed: true).count

      puts "  Total records in DB:        #{total_records}"
      puts "  Records for Title #{title}:       #{title_records}"
      puts "  Substantive changes:        #{substantive_count}"
      puts "  Removed sections:           #{removed_count}"
      puts
      puts "=" * 60

    rescue EcfrClient::Error => e
      puts
      puts "✗ Error: #{e.message}"
      puts
      puts "The scraper encountered an error while fetching or parsing data."
      puts "Please check the logs for more details."
      puts
      exit 1
    rescue StandardError => e
      puts
      puts "✗ Unexpected error: #{e.message}"
      puts e.backtrace.first(5).join("\n")
      puts
      exit 1
    end
  end

  desc "Download XML snapshots for a specific title"
  task :download_snapshots, [:title] => :environment do |t, args|
    title = args[:title] || raise("Title required. Usage: bin/rails \"scraper:download_snapshots[1]\"")

    puts "=" * 60
    puts "eCFR Snapshot Downloader"
    puts "=" * 60
    puts "Downloading snapshots for Title #{title}..."
    puts

    begin
      start_time = Time.current
      downloader = SnapshotDownloader.new
      result = downloader.download_title(title)

      elapsed_time = (Time.current - start_time).round(2)

      puts
      puts "✓ Download complete!"
      puts
      puts "Summary:"
      puts "  Title:              #{result[:title]}"
      puts "  Total dates:        #{result[:total_dates]}"
      puts "  Successfully downloaded: #{result[:successful]}"
      puts "  Skipped (exists):   #{result[:skipped]}"
      puts "  Failed:             #{result[:failed]}"
      puts "  Time elapsed:       #{elapsed_time}s"
      puts

      # Report storage statistics
      count = Snapshot.where(title: title).count
      total_size = Snapshot.where(title: title).sum(:size_bytes)
      avg_size = count > 0 ? total_size / count : 0

      puts "Storage Statistics:"
      puts "  Snapshots stored:   #{count}"
      puts "  Total size:         #{format_bytes(total_size)}"
      puts "  Average size:       #{format_bytes(avg_size)}"
      puts
      puts "=" * 60

    rescue => e
      puts
      puts "✗ Error: #{e.message}"
      puts e.backtrace.first(5).join("\n")
      puts
      exit 1
    end
  end

  desc "Download XML snapshots for all titles"
  task download_all_snapshots: :environment do
    puts "=" * 60
    puts "eCFR Snapshot Downloader - All Titles"
    puts "=" * 60
    puts

    # Get titles that have version data
    titles = ContentVersion.distinct.pluck(:title).sort

    if titles.empty?
      puts "No titles found. Please run fetch_versions first."
      exit 1
    end

    puts "Found #{titles.count} titles with version data: #{titles.join(', ')}"
    puts

    overall_start = Time.current
    overall_stats = { successful: 0, skipped: 0, failed: 0 }

    titles.each do |title|
      puts "\n" + "=" * 60
      puts "Downloading Title #{title}..."
      puts "=" * 60

      downloader = SnapshotDownloader.new
      result = downloader.download_title(title)

      overall_stats[:successful] += result[:successful]
      overall_stats[:skipped] += result[:skipped]
      overall_stats[:failed] += result[:failed]

      puts "Title #{title} complete: #{result[:successful]} downloaded, #{result[:skipped]} skipped, #{result[:failed]} failed"

      # Be nice to the API between titles
      sleep(2)
    end

    elapsed_time = (Time.current - overall_start).round(2)

    puts "\n" + "=" * 60
    puts "All titles complete!"
    puts "=" * 60
    puts "Total successful: #{overall_stats[:successful]}"
    puts "Total skipped:    #{overall_stats[:skipped]}"
    puts "Total failed:     #{overall_stats[:failed]}"
    puts "Time elapsed:     #{elapsed_time}s"
    puts "=" * 60
  end

  desc "List available titles"
  task list_titles: :environment do
    puts "eCFR Titles (typically 1-50)"
    puts
    puts "Usage: bin/rails scraper:fetch_versions[TITLE_NUMBER]"
    puts "Example: bin/rails scraper:fetch_versions[1]"
    puts
    puts "Currently scraped titles:"
    titles = ContentVersion.distinct.pluck(:title).sort
    if titles.any?
      titles.each do |title|
        count = ContentVersion.where(title: title).count
        puts "  Title #{title}: #{count} records"
      end
    else
      puts "  (none)"
    end
  end

  desc "Parse XML snapshots into CFR domain models for a specific title"
  task :parse_snapshots, [:title] => :environment do |t, args|
    title = args[:title] || raise("Title required. Usage: bin/rails \"scraper:parse_snapshots[1]\"")

    puts "=" * 60
    puts "eCFR Snapshot Parser"
    puts "=" * 60
    puts "Parsing snapshots for Title #{title}..."
    puts

    snapshots = Snapshot.where(title: title).order(:snapshot_date)

    if snapshots.empty?
      puts "No snapshots found for Title #{title}."
      puts "Run: bin/rails \"scraper:download_snapshots[#{title}]\" first"
      exit 1
    end

    puts "Found #{snapshots.count} snapshots to parse"
    puts

    begin
      start_time = Time.current
      successful = 0
      failed = 0

      snapshots.each_with_index do |snapshot, index|
        begin
          parser = SnapshotParser.new(snapshot)
          parser.parse

          successful += 1
          puts "✓ [#{index + 1}/#{snapshots.count}] Parsed #{snapshot.snapshot_date}"
        rescue => e
          failed += 1
          puts "✗ [#{index + 1}/#{snapshots.count}] Failed #{snapshot.snapshot_date}: #{e.message}"
        end
      end

      elapsed_time = (Time.current - start_time).round(2)

      puts
      puts "=" * 60
      puts "✓ Parsing complete!"
      puts
      puts "Summary:"
      puts "  Title:              #{title}"
      puts "  Snapshots parsed:   #{successful}"
      puts "  Failed:             #{failed}"
      puts "  Time elapsed:       #{elapsed_time}s"
      puts

      # Display database statistics
      puts "Database Statistics:"
      puts "  Titles:             #{CfrTitle.count}"
      puts "  Chapters:           #{CfrChapter.count}"
      puts "  Parts:              #{CfrPart.count}"
      puts "  Sections:           #{CfrSection.count}"
      puts "  Section Versions:   #{CfrSectionVersion.count}"
      puts "  Appendixes:         #{CfrAppendix.count}"
      puts
      puts "=" * 60

    rescue => e
      puts
      puts "✗ Error: #{e.message}"
      puts e.backtrace.first(5).join("\n")
      puts
      exit 1
    end
  end

  desc "Parse all snapshots"
  task parse_all_snapshots: :environment do
    titles = Snapshot.distinct.pluck(:title).sort

    if titles.empty?
      puts "No snapshots found. Please run download_snapshots first."
      exit 1
    end

    puts "Found snapshots for titles: #{titles.join(', ')}"
    puts

    titles.each do |title|
      puts "\n" + "=" * 60
      puts "Parsing Title #{title}..."
      puts "=" * 60

      snapshots = Snapshot.where(title: title).order(:snapshot_date)
      snapshots.each do |snapshot|
        parser = SnapshotParser.new(snapshot)
        parser.parse
      end

      puts "Title #{title} complete"
    end

    puts "\n✓ All snapshots parsed!"
  end

  desc "Backfill delta calculations for snapshots"
  task backfill_snapshot_deltas: :environment do
    puts "=" * 60
    puts "Backfilling Snapshot Deltas"
    puts "=" * 60
    puts

    # Process by title to ensure correct ordering
    titles = Snapshot.distinct.pluck(:title).sort
    total_updated = 0

    titles.each do |title|
      snapshots = Snapshot.where(title: title).order(:snapshot_date)
      first_snapshot = snapshots.first

      puts "Processing Title #{title} (#{snapshots.count} snapshots)..."

      snapshots.each_with_index do |snapshot, index|
        previous_snapshot = index > 0 ? snapshots[index - 1] : nil

        word_delta_from_previous = previous_snapshot ?
          (snapshot.word_count - previous_snapshot.word_count) : 0

        word_delta_from_first = snapshot == first_snapshot ?
          0 : (snapshot.word_count - first_snapshot.word_count)

        char_delta_from_previous = previous_snapshot ?
          (snapshot.character_count - previous_snapshot.character_count) : 0

        char_delta_from_first = snapshot == first_snapshot ?
          0 : (snapshot.character_count - first_snapshot.character_count)

        snapshot.update!(
          word_count_delta_from_previous: word_delta_from_previous,
          word_count_delta_from_first: word_delta_from_first,
          character_count_delta_from_previous: char_delta_from_previous,
          character_count_delta_from_first: char_delta_from_first
        )

        total_updated += 1
        puts "  ✓ #{snapshot.snapshot_date}: Δ from previous: #{word_delta_from_previous >= 0 ? '+' : ''}#{word_delta_from_previous}, Δ from first: #{word_delta_from_first >= 0 ? '+' : ''}#{word_delta_from_first}"
      end
      puts
    end

    puts "=" * 60
    puts "✓ Backfill complete!"
    puts "  Total snapshots updated: #{total_updated}"
    puts "=" * 60
  end

  desc "Backfill word counts for snapshots from their section versions"
  task backfill_snapshot_word_counts: :environment do
    puts "=" * 60
    puts "Backfilling Snapshot Word Counts"
    puts "=" * 60
    puts

    snapshots = Snapshot.all
    total = snapshots.count
    puts "Found #{total} snapshots to process"
    puts

    start_time = Time.current
    processed = 0

    snapshots.each do |snapshot|
      total_words = CfrSectionVersion.where(snapshot: snapshot).sum(:word_count)
      total_chars = CfrSectionVersion.where(snapshot: snapshot).sum(:character_count)

      snapshot.update!(
        word_count: total_words,
        character_count: total_chars
      )

      processed += 1
      puts "✓ [#{processed}/#{total}] Snapshot #{snapshot.id} (#{snapshot.snapshot_date}): #{total_words.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse} words"
    end

    elapsed_time = (Time.current - start_time).round(2)

    puts
    puts "=" * 60
    puts "✓ Backfill complete!"
    puts
    puts "Summary:"
    puts "  Snapshots processed: #{processed}"
    puts "  Time elapsed:        #{elapsed_time}s"
    puts "  Total words:         #{Snapshot.sum(:word_count).to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse}"
    puts
    puts "=" * 60
  end

  desc "Backfill word and character counts for existing section versions"
  task backfill_word_counts: :environment do
    puts "=" * 60
    puts "Backfilling Word and Character Counts"
    puts "=" * 60
    puts

    total = CfrSectionVersion.count
    puts "Found #{total} section versions to process"
    puts

    start_time = Time.current
    processed = 0
    batch_size = 500

    CfrSectionVersion.find_in_batches(batch_size: batch_size) do |batch|
      updates = batch.map do |version|
        content = version.content || ""
        word_count = content.split(/\s+/).reject(&:empty?).size
        character_count = content.length

        {
          id: version.id,
          word_count: word_count,
          character_count: character_count
        }
      end

      # Bulk update using SQL for efficiency
      CfrSectionVersion.transaction do
        updates.each do |update|
          CfrSectionVersion.where(id: update[:id]).update_all(
            word_count: update[:word_count],
            character_count: update[:character_count]
          )
        end
      end

      processed += batch.size
      progress = (processed.to_f / total * 100).round(1)
      puts "Processed #{processed}/#{total} (#{progress}%)"
    end

    elapsed_time = (Time.current - start_time).round(2)

    puts
    puts "=" * 60
    puts "✓ Backfill complete!"
    puts
    puts "Summary:"
    puts "  Records processed:  #{processed}"
    puts "  Time elapsed:       #{elapsed_time}s"
    puts

    # Display statistics
    total_words = CfrSectionVersion.sum(:word_count)
    total_chars = CfrSectionVersion.sum(:character_count)
    avg_words = total_words / processed if processed > 0

    puts "Statistics:"
    puts "  Total words:        #{total_words.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse}"
    puts "  Total characters:   #{total_chars.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse}"
    puts "  Average words/sec:  #{avg_words}"
    puts
    puts "=" * 60
  end

  desc "Enqueue background jobs to scrape all titles (3-50)"
  task scrape_all_titles: :environment do
    puts "=" * 60
    puts "Enqueuing Background Jobs for All Titles"
    puts "=" * 60
    puts

    # Titles 1 and 2 are already done, so start from 3
    titles = (3..50).to_a

    # Skip titles we've already processed (check if they have snapshots)
    already_done = Snapshot.distinct.pluck(:title).map(&:to_i)
    remaining_titles = titles - already_done

    if remaining_titles.empty?
      puts "All titles already have data. Titles processed: #{already_done.sort.join(', ')}"
      puts
      exit 0
    end

    puts "Already processed: #{already_done.sort.join(', ')}" if already_done.any?
    puts "Will process: #{remaining_titles.join(', ')}"
    puts
    puts "Enqueuing #{remaining_titles.count} jobs..."
    puts

    remaining_titles.each do |title|
      FetchVersionsJob.perform_later(title)
      puts "✓ Enqueued Title #{title}"
    end

    puts
    puts "=" * 60
    puts "✓ #{remaining_titles.count} jobs enqueued!"
    puts
    puts "Jobs will run in parallel via Solid Queue."
    puts "Monitor progress with: bin/rails runner \"puts SolidQueue::Job.count\""
    puts "Or check logs: tail -f log/development.log"
    puts
    puts "=" * 60
  end

  desc "Enqueue a single title for processing"
  task :scrape_title, [:title] => :environment do |t, args|
    title = args[:title] || raise("Title required. Usage: bin/rails \"scraper:scrape_title[3]\"")

    puts "Enqueuing Title #{title}..."
    FetchVersionsJob.perform_later(title)
    puts "✓ Job enqueued for Title #{title}"
    puts
    puts "Monitor progress: tail -f log/development.log"
  end

  desc "Download sampled snapshots for a specific title (optional strategy: yearly or quarterly)"
  task :download_sampled_snapshots, [:title, :strategy] => :environment do |t, args|
    title = args[:title] || raise("Title required. Usage: bin/rails \"scraper:download_sampled_snapshots[1,yearly]\"")
    strategy = (args[:strategy] || 'yearly').to_sym

    unless [:yearly, :quarterly].include?(strategy)
      puts "Invalid strategy: #{strategy}. Must be 'yearly' or 'quarterly'"
      exit 1
    end

    puts "=" * 60
    puts "eCFR Sampled Snapshot Downloader"
    puts "=" * 60
    puts "Enqueuing #{strategy} sampled snapshot download for Title #{title}..."
    puts

    DownloadSampledSnapshotsJob.perform_later(title, strategy: strategy)
    puts "✓ Job enqueued for Title #{title} with #{strategy} sampling"
    puts
    puts "This will download #{strategy} snapshots (earliest + latest + one per #{strategy == :yearly ? 'year' : 'quarter'})."
    puts "Monitor progress: tail -f log/development.log"
    puts
  end

  desc "Download sampled snapshots for all titles, prioritized by size (optional strategy: yearly or quarterly, default: yearly)"
  task :download_all_sampled_snapshots, [:strategy] => :environment do |t, args|
    strategy = (args[:strategy] || 'yearly').to_sym

    unless [:yearly, :quarterly].include?(strategy)
      puts "Invalid strategy: #{strategy}. Must be 'yearly' or 'quarterly'"
      exit 1
    end

    puts "=" * 60
    puts "eCFR Sampled Snapshot Downloader - All Titles (#{strategy.to_s.upcase})"
    puts "=" * 60
    puts

    # Get titles sorted by part count (smallest first)
    titles_with_parts = ContentVersion
      .group(:title)
      .select("title, COUNT(DISTINCT part) as part_count")
      .order("part_count ASC")
      .map { |t| { title: t.title, part_count: t.part_count } }

    if titles_with_parts.empty?
      puts "No titles found. Please run fetch_versions first."
      exit 1
    end

    # Check which already have snapshots
    titles_with_snapshots = Snapshot.distinct.pluck(:title)

    # Filter to missing titles
    titles_to_download = titles_with_parts.reject { |t| titles_with_snapshots.include?(t[:title]) }

    if titles_to_download.empty?
      puts "All titles already have snapshots!"
      puts "Titles with data: #{titles_with_snapshots.sort.join(', ')}"
      exit 0
    end

    puts "Found #{titles_with_parts.length} titles total"
    puts "Already have snapshots: #{titles_with_snapshots.sort.join(', ')}" if titles_with_snapshots.any?
    puts "Will download: #{titles_to_download.length} titles"
    puts "Strategy: #{strategy} (earliest + latest + one per #{strategy == :yearly ? 'year' : 'quarter'})"
    puts

    puts "Enqueuing titles by size (smallest first):"
    puts

    titles_to_download.each_with_index do |title_data, index|
      title = title_data[:title]
      part_count = title_data[:part_count]

      DownloadSampledSnapshotsJob.perform_later(title, strategy: strategy)
      puts "  #{index + 1}. Title #{title} (#{part_count} parts) - enqueued"
    end

    puts
    puts "=" * 60
    puts "✓ #{titles_to_download.length} jobs enqueued!"
    puts
    puts "Each title will download ~#{strategy} snapshots (greatly reduced download time)."
    puts "Monitor progress: tail -f log/development.log"
    puts "Or check jobs: bin/rails runner \"puts SolidQueue::Job.count\""
    puts
    puts "=" * 60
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
