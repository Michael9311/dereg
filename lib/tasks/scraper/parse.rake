namespace :scraper do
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
      puts "No snapshots found for Title #{title}. Please run download_snapshots first."
      exit 1
    end

    puts "Found #{snapshots.count} snapshots to parse"
    puts

    begin
      start_time = Time.current
      successful = 0
      failed = 0

      snapshots.each_with_index do |snapshot, index|
        parser = SnapshotParser.new(snapshot)
        parser.parse

        successful += 1
        puts "✓ [#{index + 1}/#{snapshots.count}] Parsed #{snapshot.snapshot_date}"
      rescue => e
        failed += 1
        puts "✗ [#{index + 1}/#{snapshots.count}] Failed #{snapshot.snapshot_date}: #{e.message}"
      end

      elapsed_time = (Time.current - start_time).round(2)

      puts
      puts "=" * 60
      puts "✓ Parsing complete!"
      puts
      puts "Statistics:"
      puts "  Successful:         #{successful}"
      puts "  Failed:             #{failed}"
      puts "  Time elapsed:       #{elapsed_time}s"
      puts

      puts "Domain models created:"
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

  desc "Parse all snapshots for all titles"
  task parse_all_snapshots: :environment do
    titles = Snapshot.distinct.pluck(:title).sort

    if titles.empty?
      puts "No snapshots found. Please run download_snapshots first."
      exit 1
    end

    puts "Found snapshots for titles: #{titles.join(", ")}"
    puts

    titles.each do |title|
      puts "\n" + "=" * 60
      puts "Parsing Title #{title}..."
      puts "=" * 60

      snapshots = Snapshot.where(title: title).order(:snapshot_date)

      snapshots.each_with_index do |snapshot, index|
        parser = SnapshotParser.new(snapshot)
        parser.parse
        puts "✓ [#{index + 1}/#{snapshots.count}] #{snapshot.snapshot_date}"
      rescue => e
        puts "✗ [#{index + 1}/#{snapshots.count}] Failed: #{e.message}"
      end
    end
  end
end
