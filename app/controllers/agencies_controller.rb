class AgenciesController < ApplicationController
  def index
    # Eager load associations (no need to load snapshots since we use latest_word_count)
    @agencies = Agency.includes(:child_agencies, :cfr_chapters, :agency_snapshot_aggregate)

    # Sorting
    @sort_column = params[:sort] || "sortable_name"
    @sort_direction = params[:direction] || "asc"

    case @sort_column
    when "name"
      @agencies = @agencies.order("sortable_name #{@sort_direction}")
    when "acronym"
      @agencies = @agencies.order("short_name #{@sort_direction} NULLS LAST, sortable_name ASC")
    when "chapters"
      # Count CFR chapters via subquery
      @agencies = @agencies.left_joins(:cfr_chapters)
        .group("agencies.id")
        .order("COUNT(cfr_chapters.id) #{@sort_direction}, agencies.sortable_name ASC")
        .select("agencies.*")
    when "sub_agencies"
      # Count child agencies via subquery
      @agencies = @agencies.left_joins(:child_agencies)
        .group("agencies.id")
        .order("COUNT(child_agencies_agencies.id) #{@sort_direction}, agencies.sortable_name ASC")
        .select("agencies.*")
    when "word_count"
      # Sort by precomputed latest_word_count column
      @agencies = @agencies.order("latest_word_count #{@sort_direction}, agencies.sortable_name ASC")
    else
      @agencies = @agencies.order(:sortable_name)
    end
  end

  def show
    @agency = Agency.find(params[:id])

    # Get agency snapshots (precomputed word counts)
    @agency_snapshots = @agency.agency_snapshots.order(:snapshot_date)

    # Get date from params or default to most recent snapshot
    @as_of_date = if params[:date]
      Date.parse(params[:date])
    elsif @agency_snapshots.any?
      @agency_snapshots.last.snapshot_date
    else
      Date.today
    end

    # Get chapters for this agency
    @chapters = @agency.cfr_chapters
      .includes(:cfr_title, :chapter_versions)
      .order("cfr_titles.number, cfr_chapters.number")
  end
end
