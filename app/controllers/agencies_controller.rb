class AgenciesController < ApplicationController
  def index
    # Get all parent agencies (top-level) with their child agencies
    @parent_agencies = Agency.where(parent_agency_id: nil)
                             .includes(:child_agencies, :cfr_chapters)
                             .order(:sortable_name)

    # Get latest snapshot date for word counts
    @latest_snapshot_date = Snapshot.order(:snapshot_date).last&.snapshot_date || Date.today
  end

  def show
    @agency = Agency.find(params[:id])

    # Get available snapshot dates from existing snapshots
    # We'll use the union of all snapshot dates across all titles
    @snapshot_dates = Snapshot.select(:snapshot_date)
                              .distinct
                              .order(:snapshot_date)
                              .pluck(:snapshot_date)

    # Get date from params or default to most recent snapshot
    @as_of_date = if params[:date]
                    Date.parse(params[:date])
                  elsif @snapshot_dates.any?
                    @snapshot_dates.last
                  else
                    Date.today
                  end

    # Get chapters for this agency
    @chapters = @agency.cfr_chapters
                      .includes(:cfr_title, :chapter_versions)
                      .order("cfr_titles.number, cfr_chapters.number")
  end
end
