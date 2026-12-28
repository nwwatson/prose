module Ai
  module Configurable
    extend ActiveSupport::Concern

    private

    def configure_ruby_llm!
      ::Ai::Client.configure!
    end

    # Only admins can open the settings page, where the keys are entered.
    def ai_setup_path
      current_user.admin? ? edit_admin_settings_path : admin_root_path
    end

    def require_ai_configured
      unless SiteSetting.current.ai_configured?
        redirect_to ai_setup_path, alert: t("flash.ai.configurable.add_api_keys")
      end
    end

    def require_image_ai_configured
      settings = SiteSetting.current
      unless settings.image_ai_configured?
        provider = settings.image_model_provider&.to_s&.titleize || t("flash.ai.configurable.image_provider")
        redirect_to ai_setup_path,
          alert: t("flash.ai.configurable.add_image_api_keys", provider: provider)
      end
    end
  end
end
