module Api
  module V1
    class BaseController < ApplicationController
      # Skip CSRF token verification for API requests
      skip_before_action :verify_authenticity_token

      # Ensure only JSON responses
      before_action :set_default_format

      private

      def set_default_format
        request.format = :json
      end

      # Standard error response format
      def render_error(message, status = :unprocessable_entity)
        render json: { error: message }, status: status
      end

      # Standard not found response
      def render_not_found(resource = "Record")
        render json: { error: "#{resource} not found" }, status: :not_found
      end
    end
  end
end
