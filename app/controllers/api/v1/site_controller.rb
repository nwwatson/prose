module Api
  module V1
    class SiteController < Api::V1::BaseController
      def show
        render json: Mcp::SiteInfo.call(user: Current.user)
      end
    end
  end
end
