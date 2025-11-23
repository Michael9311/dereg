module Api
  module V1
    class TopicsController < BaseController
      before_action :set_topic, only: [:show, :stats]

      # GET /api/v1/topics
      def index
        topics = Topic.all.order(:name)
        latest_snapshot_date = Snapshot.order(:snapshot_date).last&.snapshot_date || Date.today

        render json: {
          topics: topics.map { |topic| topic_json(topic, latest_snapshot_date) },
          total: topics.count
        }
      end

      # GET /api/v1/topics/:id
      def show
        latest_snapshot_date = Snapshot.order(:snapshot_date).last&.snapshot_date || Date.today

        render json: {
          topic: topic_json(@topic, latest_snapshot_date, include_details: true)
        }
      end

      # GET /api/v1/topics/:id/stats
      def stats
        latest_snapshot = @topic.topic_snapshots.order(:snapshot_date).last
        first_snapshot = @topic.topic_snapshots.order(:snapshot_date).first

        render json: {
          topic: topic_json(@topic, latest_snapshot&.snapshot_date || Date.today),
          stats: {
            sections_count: @topic.cfr_sections.count,
            latest_word_count: latest_snapshot&.word_count,
            snapshots_count: @topic.topic_snapshots.count,
            earliest_snapshot: first_snapshot&.snapshot_date,
            latest_snapshot: latest_snapshot&.snapshot_date,
            growth_percent: calculate_growth(first_snapshot, latest_snapshot)
          }
        }
      end

      private

      def set_topic
        @topic = Topic.find_by(id: params[:id])
        render_not_found("Topic") unless @topic
      end

      def topic_json(topic, snapshot_date, include_details: false)
        data = {
          id: topic.id,
          name: topic.name,
          slug: topic.slug,
          sections_count: topic.cfr_sections.count,
          latest_word_count: topic.word_count_at(snapshot_date)
        }

        if include_details
          data[:description] = topic.description
          data[:keywords] = topic.keyword_pattern&.split("|")
        end

        data
      end

      def calculate_growth(first_snapshot, latest_snapshot)
        return nil unless first_snapshot && latest_snapshot
        return nil if first_snapshot.word_count == 0

        ((latest_snapshot.word_count - first_snapshot.word_count).to_f / first_snapshot.word_count * 100).round(2)
      end
    end
  end
end
