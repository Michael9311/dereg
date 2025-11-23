namespace :scraper do
  # Manual skip list for problematic titles
  SKIP_TITLES = ["7", "29", "40"].freeze

  # Helper method for formatting bytes
  def format_bytes(bytes)
    if bytes < 1024
      "#{bytes} B"
    elsif bytes < 1024 * 1024
      "#{(bytes / 1024.0).round(1)} KB"
    else
      "#{(bytes / 1024.0 / 1024.0).round(2)} MB"
    end
  end

  desc "Download snapshots for all dates for a given title"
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
      puts "=" * 60
      puts "✓ Download complete!"
      puts
      puts "Statistics:"
      puts "  Downloaded:         #{result[:successful]}"
      puts "  Skipped (exists):   #{result[:skipped]}"
      puts "  Failed:             #{result[:failed]}"
      puts "  Time elapsed:       #{elapsed_time}s"
      puts

      # Report storage statistics
      count = Snapshot.where(title: title).count
      total_size = Snapshot.where(title: title).sum(:size_bytes)
      avg_size = (count > 0) ? total_size / count : 0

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

  desc "Download all snapshots for all titles"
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

    puts "Found #{titles.count} titles with version data: #{titles.join(", ")}"
    puts

    overall_start = Time.current
    overall_stats = {successful: 0, skipped: 0, failed: 0}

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

  desc "Download sampled snapshots for a specific title (optional strategy: yearly or quarterly)"
  task :download_sampled_snapshots, [:title, :strategy] => :environment do |t, args|
    title = args[:title] || raise("Title required. Usage: bin/rails \"scraper:download_sampled_snapshots[1,yearly]\"")
    strategy = (args[:strategy] || "yearly").to_sym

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
    puts "This will download #{strategy} snapshots (earliest + latest + one per #{(strategy == :yearly) ? "year" : "quarter"})."
    puts "Monitor progress: tail -f log/development.log"
    puts
  end

  desc "Download sampled snapshots for all titles, prioritized by size (optional strategy: yearly or quarterly, default: yearly)"
  task :download_all_sampled_snapshots, [:strategy] => :environment do |t, args|
    strategy = (args[:strategy] || "yearly").to_sym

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
      .map { |t| {title: t.title, part_count: t.part_count} }

    if titles_with_parts.empty?
      puts "No titles found. Please run fetch_versions first."
      exit 1
    end

    # Only exclude titles in the skip list (let duplication detection handle existing snapshots)
    titles_to_download = titles_with_parts.reject { |t| SKIP_TITLES.include?(t[:title]) }

    if titles_to_download.empty?
      puts "All titles are in the skip list!"
      exit 0
    end

    puts "Found #{titles_with_parts.length} titles total"
    puts "Skipped (manual skip list): #{SKIP_TITLES.join(", ")}" if SKIP_TITLES.any?
    puts "Will download: #{titles_to_download.length} titles"
    puts "Strategy: #{strategy} (earliest + latest + one per #{(strategy == :yearly) ? "year" : "quarter"})"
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
end
