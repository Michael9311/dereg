namespace :topics do
  desc "Rebuild FTS5 full-text search index for section subjects"
  task rebuild_fts_index: :environment do
    puts "=" * 60
    puts "REBUILDING FTS5 INDEX FOR SECTION SUBJECTS"
    puts "=" * 60

    # Clear existing FTS data
    ActiveRecord::Base.connection.execute("DELETE FROM cfr_section_subjects_fts")

    puts "Populating FTS5 index from current section versions..."
    puts ""

    total_count = CfrSection.joins(:section_versions)
                            .where("cfr_section_versions.valid_to IS NULL")
                            .distinct
                            .count

    puts "Total sections to index: #{total_count}"
    puts ""

    indexed_count = 0
    batch_size = 1000

    CfrSection.joins(:section_versions)
              .where("cfr_section_versions.valid_to IS NULL")
              .distinct
              .find_in_batches(batch_size: batch_size) do |batch|
      batch.each do |section|
        current_version = section.section_versions.find_by(valid_to: nil)
        next unless current_version&.subject.present?

        # Use rowid to store section_id (UNINDEXED columns don't work in FTS5)
        # NOTE: Parameterized queries don't work with FTS5 in SQLite3, must use string interpolation with proper escaping
        escaped_subject = ActiveRecord::Base.connection.quote(current_version.subject)
        ActiveRecord::Base.connection.execute(
          "INSERT INTO cfr_section_subjects_fts (rowid, subject) VALUES (#{section.id}, #{escaped_subject})"
        )

        indexed_count += 1
      end

      # Progress indicator
      print "\r  Indexed: #{indexed_count} / #{total_count} (#{(indexed_count.to_f / total_count * 100).round(1)}%)"
    end

    puts "\n"
    puts "=" * 60
    puts "FTS5 INDEX REBUILD COMPLETE"
    puts "=" * 60
    puts "Indexed #{indexed_count} section subjects"
  end

  desc "Extract topics from CFR section subjects using keyword patterns"
  task extract_from_sections: :environment do
    puts "Extracting topics from CFR section subjects..."

    # Define common regulatory topics with keyword patterns
    topic_definitions = [
      {
        name: "Environmental Protection",
        slug: "environmental-protection",
        description: "Regulations related to environmental protection, conservation, pollution control, and natural resources",
        keywords: %w[environment environmental pollution emission water air quality conservation wildlife endangered hazardous waste cleanup remediation]
      },
      {
        name: "Safety & Health",
        slug: "safety-health",
        description: "Regulations related to safety standards, occupational health, and public safety",
        keywords: %w[safety health hazard occupational worker workplace injury accident emergency protection equipment protective]
      },
      {
        name: "Financial & Banking",
        slug: "financial-banking",
        description: "Regulations related to banking, financial services, securities, and monetary policy",
        keywords: %w[bank banking financial finance securities investment credit loan deposit insurance monetary treasury federal reserve]
      },
      {
        name: "Privacy & Data Protection",
        slug: "privacy-data",
        description: "Regulations related to privacy, data protection, information security, and confidentiality",
        keywords: %w[privacy data confidential personal information security record disclosure consent protected confidentiality]
      },
      {
        name: "Healthcare & Medical",
        slug: "healthcare-medical",
        description: "Regulations related to healthcare, medical services, drugs, and public health",
        keywords: %w[health medical hospital patient drug pharmaceutical clinical prescription medicare medicaid treatment disease]
      },
      {
        name: "Labor & Employment",
        slug: "labor-employment",
        description: "Regulations related to labor standards, employment, wages, and worker rights",
        keywords: %w[labor employment wage employee employer work compensation benefit retirement pension collective bargaining union]
      },
      {
        name: "Transportation",
        slug: "transportation",
        description: "Regulations related to transportation, vehicles, aviation, and shipping",
        keywords: %w[transportation vehicle motor carrier aviation aircraft flight airport highway rail railroad maritime vessel shipping]
      },
      {
        name: "Energy & Utilities",
        slug: "energy-utilities",
        description: "Regulations related to energy production, utilities, and power generation",
        keywords: %w[energy electric electricity power utility gas natural petroleum coal nuclear renewable generation transmission distribution]
      },
      {
        name: "Food & Agriculture",
        slug: "food-agriculture",
        description: "Regulations related to food safety, agriculture, and farming",
        keywords: %w[food agriculture agricultural farm farming crop livestock meat poultry dairy nutrition label pesticide organic]
      },
      {
        name: "Communications & Technology",
        slug: "communications-technology",
        description: "Regulations related to telecommunications, broadcasting, and technology",
        keywords: %w[communication telecommunications broadcast radio television telephone wireless internet spectrum cable satellite]
      },
      {
        name: "Education",
        slug: "education",
        description: "Regulations related to education, schools, and academic institutions",
        keywords: %w[education educational school student teacher university college academic training curriculum instruction]
      },
      {
        name: "Housing & Construction",
        slug: "housing-construction",
        description: "Regulations related to housing, construction, and building standards",
        keywords: %w[housing construction building residential property real estate mortgage home apartment development zoning]
      },
      {
        name: "Trade & Commerce",
        slug: "trade-commerce",
        description: "Regulations related to trade, commerce, and business operations",
        keywords: %w[trade commerce business export import customs tariff international foreign market competition antitrust]
      },
      {
        name: "Tax & Revenue",
        slug: "tax-revenue",
        description: "Regulations related to taxation, revenue, and fiscal policy",
        keywords: %w[tax taxation revenue excise duty customs tariff income deduction exemption assessment collection]
      },
      {
        name: "Immigration & Naturalization",
        slug: "immigration",
        description: "Regulations related to immigration, visas, and citizenship",
        keywords: %w[immigration immigrant visa citizenship naturalization alien border admission deportation refugee asylum]
      },
      {
        name: "Defense & Military",
        slug: "defense-military",
        description: "Regulations related to defense, military operations, and national security",
        keywords: %w[defense military armed forces navy army air force marine veteran national security weapon]
      },
      {
        name: "Legal & Judicial",
        slug: "legal-judicial",
        description: "Regulations related to legal procedures, courts, and justice",
        keywords: %w[legal court judicial justice litigation attorney lawyer proceeding evidence trial appeal judgment]
      },
      {
        name: "Licensing & Permits",
        slug: "licensing-permits",
        description: "Regulations related to licensing, permits, and certifications",
        keywords: %w[license licensing permit certification approval authorization application registration qualified certification]
      },
      {
        name: "Reporting & Disclosure",
        slug: "reporting-disclosure",
        description: "Regulations related to reporting requirements, disclosures, and documentation",
        keywords: %w[report reporting disclosure notice notification statement submission filing record documentation]
      },
      {
        name: "Standards & Specifications",
        slug: "standards-specifications",
        description: "Regulations related to technical standards, specifications, and requirements",
        keywords: %w[standard specification requirement testing test measurement calibration quality performance]
      }
    ]

    # Create or update topics
    topic_definitions.each do |definition|
      topic = Topic.find_or_initialize_by(slug: definition[:slug])
      topic.name = definition[:name]
      topic.description = definition[:description]
      topic.keyword_pattern = definition[:keywords].join("|")
      topic.save!
      puts "  ✓ Created/updated topic: #{topic.name}"
    end

    # Map sections to topics based on keyword matching
    puts "\nMapping sections to topics..."

    Topic.find_each do |topic|
      keywords = topic.keyword_pattern.split("|")
      mapped_count = 0

      # Build FTS5 MATCH query with OR-ed keywords
      # FTS5 automatically handles word boundaries and stemming
      fts_query = keywords.join(" OR ")

      # Query FTS5 table for matching sections
      # Use rowid as section_id, BM25 rank for relevance (lower is better)
      # Must use select_all for proper result handling
      fts_results = ActiveRecord::Base.connection.select_all(
        "SELECT rowid as section_id, bm25(cfr_section_subjects_fts) as rank
         FROM cfr_section_subjects_fts
         WHERE cfr_section_subjects_fts MATCH '#{ActiveRecord::Base.connection.quote_string(fts_query)}'
         ORDER BY rank"
      )

      # Extract section IDs from FTS results
      section_ids = fts_results.map { |row| row['section_id'] }

      # Create mappings for matching sections
      section_ids.each do |section_id|
        mapping = TopicSectionMapping.find_or_create_by(
          topic_id: topic.id,
          cfr_section_id: section_id
        )
        mapped_count += 1 if mapping.persisted?
      end

      puts "  ✓ Mapped #{mapped_count} sections to '#{topic.name}'"
    end

    # Print summary
    puts "\n" + "=" * 60
    puts "Topic Extraction Summary:"
    puts "=" * 60
    Topic.includes(:cfr_sections).find_each do |topic|
      section_count = topic.cfr_sections.count
      puts "  #{topic.name.ljust(35)} #{section_count} sections"
    end
    puts "=" * 60
  end

  desc "Compute topic snapshots from existing section snapshots (enqueues jobs for parallel processing)"
  task compute_snapshots: :environment do
    puts "=" * 60
    puts "ENQUEUING TOPIC SNAPSHOT COMPUTATION JOBS"
    puts "=" * 60

    # Get all unique snapshot dates across all titles
    snapshot_dates = Snapshot.select(:snapshot_date)
                            .distinct
                            .order(:snapshot_date)
                            .pluck(:snapshot_date)

    puts "Found #{snapshot_dates.count} unique snapshot dates"
    puts ""

    # Get all topics with mapped sections
    topics_with_sections = Topic.joins(:cfr_sections).distinct

    puts "Enqueuing jobs for #{topics_with_sections.count} topics..."
    puts ""

    # Convert dates to strings for JSON serialization in jobs
    date_strings = snapshot_dates.map(&:to_s)

    # Enqueue one job per topic
    topics_with_sections.find_each do |topic|
      ComputeTopicSnapshotsJob.perform_later(topic.id, date_strings)
      puts "  ✓ Enqueued job for: #{topic.name}"
    end

    puts "\n" + "=" * 60
    puts "JOBS ENQUEUED"
    puts "=" * 60
    puts "Total jobs: #{topics_with_sections.count}"
    puts "Run 'bin/jobs' to start processing (can run multiple workers for parallelization)"
    puts ""
    puts "To process inline without jobs, use:"
    puts "  bin/rails topics:compute_snapshots_inline"
  end

  desc "Compute topic snapshots inline (without jobs, for testing)"
  task compute_snapshots_inline: :environment do
    puts "=" * 60
    puts "COMPUTING TOPIC SNAPSHOTS (INLINE)"
    puts "=" * 60

    # Get all unique snapshot dates across all titles
    snapshot_dates = Snapshot.select(:snapshot_date)
                            .distinct
                            .order(:snapshot_date)
                            .pluck(:snapshot_date)

    puts "Found #{snapshot_dates.count} unique snapshot dates"
    puts ""

    # Get all topics with mapped sections
    topics_with_sections = Topic.joins(:cfr_sections).distinct

    puts "Processing #{topics_with_sections.count} topics with CFR sections..."
    puts ""

    total_created = 0
    total_updated = 0
    total_skipped = 0

    topics_with_sections.find_each do |topic|
      puts "Topic: #{topic.name}"

      topic_snapshots = []

      snapshot_dates.each do |date|
        # Compute word count for this topic on this date
        word_count = topic.total_word_count_at(date)

        # Skip if zero (topic had no data at this point)
        next if word_count == 0

        # Find or initialize the snapshot
        snapshot = TopicSnapshot.find_or_initialize_by(
          topic: topic,
          snapshot_date: date
        )

        if snapshot.new_record?
          total_created += 1
        elsif snapshot.word_count != word_count
          total_updated += 1
        else
          total_skipped += 1
        end

        snapshot.word_count = word_count
        # Note: character_count could be computed similarly if needed
        topic_snapshots << snapshot
      end

      # Compute deltas for this topic
      topic_snapshots.sort_by!(&:snapshot_date)
      first_count = topic_snapshots.first&.word_count || 0

      topic_snapshots.each_with_index do |snapshot, index|
        previous_count = index > 0 ? topic_snapshots[index - 1].word_count : snapshot.word_count

        snapshot.word_count_delta_from_previous = snapshot.word_count - previous_count
        snapshot.word_count_delta_from_first = snapshot.word_count - first_count
      end

      # Save snapshots
      topic_snapshots.each(&:save!)

      puts "  ✓ Processed #{topic_snapshots.count} snapshots"
    end

    puts "\n" + "=" * 60
    puts "COMPUTATION COMPLETE"
    puts "=" * 60
    puts "Created: #{total_created}"
    puts "Updated: #{total_updated}"
    puts "Skipped: #{total_skipped}"
    puts "Total topic snapshots in DB: #{TopicSnapshot.count}"
  end

  desc "Compute topic snapshot aggregates for efficient sparkline charts"
  task compute_aggregates: :environment do
    puts "Computing topic snapshot aggregates..."

    topics_with_snapshots = Topic.joins(:topic_snapshots).distinct

    topics_with_snapshots.find_each do |topic|
      # Get all snapshots for this topic, ordered by date
      all_snapshots = topic.topic_snapshots.order(:snapshot_date).to_a

      next if all_snapshots.empty?

      # Sample to approximately 32 quarterly points
      sampled = []
      if all_snapshots.length <= 32
        sampled = all_snapshots
      else
        sample_rate = (all_snapshots.length / 32.0).ceil

        all_snapshots.each_with_index do |snapshot, index|
          sampled << snapshot if index % sample_rate == 0
        end

        # Always include the last point
        sampled << all_snapshots.last unless sampled.last == all_snapshots.last
      end

      # Convert to JSON-friendly format
      sampled_data = sampled.map do |snapshot|
        {
          date: snapshot.snapshot_date.strftime("%b %d, %Y"),
          word_count: snapshot.word_count,
          quarter: "Q#{(snapshot.snapshot_date.month - 1) / 3 + 1} #{snapshot.snapshot_date.year}"
        }
      end

      # Create or update the aggregate
      aggregate = topic.topic_snapshot_aggregate || topic.build_topic_snapshot_aggregate
      aggregate.sampled_snapshots = sampled_data
      aggregate.save!

      puts "  ✓ #{topic.name}: #{sampled_data.length} sampled points"
    end

    puts "\nDone! Computed aggregates for #{topics_with_snapshots.count} topics."
  end
end
