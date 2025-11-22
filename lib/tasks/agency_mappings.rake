namespace :agencies do
  desc "Update agency chapter mappings for newly scraped chapters"
  task update_mappings: :environment do
    puts "=" * 60
    puts "UPDATING AGENCY CHAPTER MAPPINGS"
    puts "=" * 60

    # Fetch fresh agency data
    url = "https://www.ecfr.gov/api/admin/v1/agencies.json"
    response = HTTParty.get(url)
    data = response.parsed_response

    total_mapped = 0
    total_skipped = 0
    total_new = 0

    # Process each agency and their CFR references
    process_agency = lambda do |agency_data|
      agency = Agency.find_by(slug: agency_data["slug"])

      unless agency
        puts "Warning: Agency not found: #{agency_data["slug"]}"
        return
      end

      agency_data["cfr_references"]&.each do |ref|
        # Find the chapter by title number and chapter number
        chapter = CfrChapter.joins(:cfr_title)
          .find_by(cfr_titles: { number: ref["title"].to_s }, number: ref["chapter"])

        if chapter
          # Try to create the mapping (will skip if already exists due to unique constraint)
          mapping = AgencyChapterMapping.find_or_initialize_by(
            agency: agency,
            cfr_chapter: chapter
          )

          if mapping.new_record?
            if mapping.save
              total_new += 1
              puts "✓ NEW: #{agency.name} → Title #{ref["title"]}, Chapter #{ref["chapter"]}"
            else
              puts "✗ Failed to map: #{agency.name} → Title #{ref["title"]}, Chapter #{ref["chapter"]}"
            end
          else
            total_skipped += 1
          end

          total_mapped += 1
        end
      end

      # Recursively process children
      agency_data["children"]&.each do |child_data|
        process_agency.call(child_data)
      end
    end

    # Process all agencies
    data["agencies"].each do |agency_data|
      process_agency.call(agency_data)
    end

    puts "\n" + "=" * 60
    puts "UPDATE COMPLETE"
    puts "=" * 60
    puts "Total mappings processed: #{total_mapped}"
    puts "  - New mappings created: #{total_new}"
    puts "  - Existing mappings: #{total_skipped}"
    puts "\nDatabase totals:"
    puts "  - Agencies: #{Agency.count}"
    puts "  - Chapters: #{CfrChapter.count}"
    puts "  - Agency-Chapter mappings: #{AgencyChapterMapping.count}"

    # Show coverage
    mapped_chapters = CfrChapter.joins(:agency_chapter_mappings).distinct.count
    total_chapters = CfrChapter.count
    coverage = total_chapters > 0 ? (mapped_chapters.to_f / total_chapters * 100).round(1) : 0
    puts "  - Chapter coverage: #{mapped_chapters} / #{total_chapters} (#{coverage}%)"
  end
end
