module Api
  module V1
    class BaseController < ActionController::API
      # Declared before the token check so unauthenticated requests are throttled too.
      # Per token, with a looser per-IP limit behind it (see Mcp::SessionsController).
      rate_limit to: Api::TokenAuthenticatable::RATE_LIMIT_PER_TOKEN, within: 1.minute, by: -> { api_rate_limit_key }, name: "token"
      rate_limit to: Api::TokenAuthenticatable::RATE_LIMIT_PER_IP, within: 1.minute, name: "ip"

      include Api::TokenAuthenticatable
      include Mcp::ContentLookup

      rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
      rescue_from ActiveRecord::RecordInvalid, with: :render_unprocessable
      rescue_from ActionController::ParameterMissing, with: :render_bad_request

      private

      def render_not_found(exception)
        render json: { error: exception.message }, status: :not_found
      end

      def render_unprocessable(exception)
        render_error(exception.record.errors.full_messages.to_sentence)
      end

      def render_bad_request(exception)
        render json: { error: exception.message }, status: :bad_request
      end

      def render_error(message, status: :unprocessable_entity)
        render json: { error: message }, status: status
      end

      def set_pagination_headers(page:, per_page:, total:)
        response.set_header("X-Total-Count", total.to_s)

        links = []
        links << %(<#{pagination_url(page + 1, per_page)}>; rel="next") if page * per_page < total
        links << %(<#{pagination_url(page - 1, per_page)}>; rel="prev") if page > 1
        response.set_header("Link", links.join(", ")) if links.any?
      end

      def pagination_url(page, per_page)
        url_for(request.query_parameters.merge(page: page, per_page: per_page, only_path: false, controller: controller_name, action: action_name))
      end
    end
  end
end
