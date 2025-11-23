module Api
  module V1
    class AgenciesController < BaseController
      before_action :set_agency, only: [:show, :stats]

      # GET /api/v1/agencies
      def index
        agencies = Agency.all.order(:name)

        render json: {
          agencies: agencies.map { |agency| agency_json(agency) },
          total: agencies.count
        }
      end

      # GET /api/v1/agencies/:id
      def show
        render json: {
          agency: agency_json(@agency, include_details: true)
        }
      end

      # GET /api/v1/agencies/:id/stats
      def stats
        latest_snapshot = @agency.agency_snapshots.order(:snapshot_date).last
        first_snapshot = @agency.agency_snapshots.order(:snapshot_date).first

        render json: {
          agency: agency_json(@agency),
          stats: {
            latest_word_count: @agency.latest_word_count,
            word_count_growth_1_year: @agency.word_count_growth_1_year,
            word_count_growth_5_year: @agency.word_count_growth_5_year,
            content_hash: latest_snapshot&.content_hash,
            chapters_count: @agency.cfr_chapters.count,
            snapshots_count: @agency.agency_snapshots.count,
            earliest_snapshot: first_snapshot&.snapshot_date,
            latest_snapshot: latest_snapshot&.snapshot_date
          }
        }
      end

      private

      def set_agency
        @agency = Agency.find_by(id: params[:id])
        render_not_found("Agency") unless @agency
      end

      def agency_json(agency, include_details: false)
        data = {
          id: agency.id,
          name: agency.name,
          slug: agency.slug,
          display_name: agency.display_name,
          short_name: agency.short_name,
          latest_word_count: agency.latest_word_count,
          word_count_growth_1_year: agency.word_count_growth_1_year,
          word_count_growth_5_year: agency.word_count_growth_5_year
        }

        if include_details
          latest_snapshot = agency.agency_snapshots.order(:snapshot_date).last
          data[:content_hash] = latest_snapshot&.content_hash
          data[:parent_agency_id] = agency.parent_agency_id
        end

        data
      end
    end
  end
end
