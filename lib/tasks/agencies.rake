namespace :agencies do
  desc "Import agencies from eCFR API"
  task import: :environment do
    url = "https://www.ecfr.gov/api/admin/v1/agencies.json"
    response = HTTParty.get(url)
    data = response.parsed_response

    puts "=" * 60
    puts "IMPORTING AGENCIES FROM eCFR API"
    puts "=" * 60

    Agency.transaction do
      data["agencies"].each do |agency_data|
        import_agency(agency_data, parent: nil)
      end
    end

    puts "\n" + "=" * 60
    puts "IMPORT COMPLETE"
    puts "=" * 60
    puts "Total agencies imported: #{Agency.count}"
    puts "  - Parent agencies: #{Agency.where(parent_agency_id: nil).count}"
    puts "  - Child agencies: #{Agency.where.not(parent_agency_id: nil).count}"
    puts "Total chapter mappings: #{AgencyChapterMapping.count}"
    puts "\n"

    # Report on coverage
    total_chapters = CfrChapter.count
    mapped_chapters = CfrChapter.joins(:agency_chapter_mappings).distinct.count
    puts "Chapter coverage: #{mapped_chapters} / #{total_chapters} (#{(mapped_chapters.to_f / total_chapters * 100).round(1)}%)"

    # Find unmapped chapters
    unmapped = CfrChapter.left_joins(:agency_chapter_mappings)
                        .where(agency_chapter_mappings: { id: nil })
                        .includes(:cfr_title)
    if unmapped.any?
      puts "\nUnmapped chapters (#{unmapped.count}):"
      unmapped.each do |chapter|
        puts "  - Title #{chapter.cfr_title.number}, Chapter #{chapter.number}"
      end
    end
  end

  def import_agency(data, parent:)
    puts "\nImporting: #{data["name"]}"
    puts "  Slug: #{data["slug"]}"
    puts "  Parent: #{parent&.name || "None (top-level)"}"

    agency = Agency.find_or_initialize_by(slug: data["slug"])
    agency.assign_attributes(
      name: data["name"],
      short_name: data["short_name"],
      display_name: data["display_name"],
      sortable_name: data["sortable_name"],
      parent_agency: parent
    )

    if agency.save
      puts "  ✓ Saved agency"
    else
      puts "  ✗ Failed to save: #{agency.errors.full_messages.join(", ")}"
      return
    end

    # Import CFR chapter references
    if data["cfr_references"]&.any?
      puts "  CFR references: #{data["cfr_references"].count}"
      data["cfr_references"].each do |ref|
        # Find the chapter by title number and chapter number
        chapter = CfrChapter.joins(:cfr_title)
          .find_by(cfr_titles: { number: ref["title"].to_s }, number: ref["chapter"])

        if chapter
          mapping = AgencyChapterMapping.find_or_create_by!(
            agency: agency,
            cfr_chapter: chapter
          )
          puts "    ✓ Mapped to Title #{ref["title"]}, Chapter #{ref["chapter"]}"
        else
          puts "    ✗ Chapter not found: Title #{ref["title"]}, Chapter #{ref["chapter"]}"
        end
      end
    else
      puts "  No CFR references"
    end

    # Recursively import children
    if data["children"]&.any?
      puts "  Child agencies: #{data["children"].count}"
      data["children"].each do |child_data|
        import_agency(child_data, parent: agency)
      end
    end

    agency
  end
end
