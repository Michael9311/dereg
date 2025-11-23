namespace :scraper do
  desc "Fetch eCFR version data for a given title (default: 1)"
  task :fetch_versions, [:title] => :environment do |t, args|
    title = args[:title] || "1"

    puts "=" * 60
    puts "eCFR Version Scraper"
    puts "=" * 60
    puts "Fetching data for Title #{title}..."
    puts

    begin
      client = EcfrClient.new
      start_time = Time.current

      # Fetch versions
      response = client.fetch_versions(title: title)

      # Parse and save
      ContentVersionParser.parse_and_save(response, title)

      elapsed_time = (Time.current - start_time).round(2)

      puts
      puts "=" * 60
      puts "✓ Success!"
      puts "  Time elapsed: #{elapsed_time}s"
      puts

      # Show statistics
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
    rescue => e
      puts
      puts "✗ Unexpected error: #{e.message}"
      puts e.backtrace.first(5).join("\n")
      puts
      exit 1
    end
  end

  desc "Fetch all eCFR titles (enqueues background jobs)"
  task fetch_all_versions: :environment do
    puts "=" * 60
    puts "eCFR Version Scraper - All Titles"
    puts "=" * 60
    puts

    # Titles 1 and 2 are already done, so start from 3
    titles = (3..50).to_a

    # Skip titles we've already processed (check if they have snapshots)
    already_done = Snapshot.distinct.pluck(:title).map(&:to_i)
    remaining_titles = titles - already_done

    if remaining_titles.empty?
      puts "All titles already have data. Titles processed: #{already_done.sort.join(", ")}"
      puts
      exit 0
    end

    puts "Already processed: #{already_done.sort.join(", ")}" if already_done.any?
    puts "Will process: #{remaining_titles.join(", ")}"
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
    puts "Start the job worker with: bin/jobs"
    puts "Monitor progress: tail -f log/development.log"
    puts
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
end
