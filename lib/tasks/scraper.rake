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
