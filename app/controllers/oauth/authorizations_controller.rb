module Oauth
  # The OAuth authorization endpoint. GET validates the request and shows the
  # consent screen to a signed-in user (sending anyone else to sign in and back);
  # POST records the user's decision and redirects to the client with a code or
  # an error.
  #
  # An unknown client or unregistered redirect_uri is reported on a page here and
  # never redirected, so this endpoint can't be used as an open redirect. Every
  # other error goes back to the client, as RFC 6749 §4.1.2.1 asks.
  class AuthorizationsController < ApplicationController
    layout "admin_auth"

    rate_limit to: 30, within: 1.minute

    before_action :load_client
    before_action :validate_authorization_request
    before_action :require_sign_in_to_authorize

    # Carried through the consent form so the POST is validated like the GET.
    AUTHORIZATION_PARAMS = %i[client_id redirect_uri response_type code_challenge code_challenge_method state resource scope].freeze

    def new
      @authorization_params = AUTHORIZATION_PARAMS.index_with { |name| string_param(name) }.compact
    end

    def create
      return redirect_to_client(error: "access_denied") unless params[:decision] == "allow"

      _code, raw_code = OauthAuthorizationCode.issue!(
        client: @client, user: current_user, redirect_uri: @redirect_uri,
        code_challenge: string_param(:code_challenge), resource: @resource
      )
      @client.touch_usage!
      redirect_to_client(code: raw_code)
    end

    private

    def load_client
      @client = ClientResolver.call(string_param(:client_id))
      @redirect_uri = string_param(:redirect_uri)
      render_error(:invalid_redirect_uri) unless @redirect_uri && @client.redirect_uri_allowed?(@redirect_uri)
    rescue Error
      render_error(:invalid_client)
    end

    def validate_authorization_request
      return redirect_to_client(error: "unsupported_response_type") unless string_param(:response_type) == "code"
      unless Pkce.valid_challenge?(string_param(:code_challenge), string_param(:code_challenge_method))
        return redirect_to_client(error: "invalid_request", error_description: "an S256 code_challenge is required")
      end

      @resource = string_param(:resource)&.then { |resource| Resources.normalize(resource) }
      redirect_to_client(error: "invalid_target") if @resource && !Resources.all(request.base_url).include?(@resource)
    end

    def require_sign_in_to_authorize
      return if signed_in?

      session[:return_to_after_authenticating] = request.fullpath unless request.post?
      redirect_to_login
    end

    # Adds the response to the registered redirect URI, keeping its own query.
    # `iss` (RFC 9207) lets the client confirm which server answered.
    def redirect_to_client(response_params)
      uri = URI.parse(@redirect_uri)
      response_params = response_params.merge(state: string_param(:state), iss: request.base_url).compact
      uri.query = URI.encode_www_form(URI.decode_www_form(uri.query.to_s) + response_params.map { |k, v| [ k.to_s, v ] })
      redirect_to uri.to_s, allow_other_host: true, status: :see_other
    end

    def render_error(reason)
      @reason = reason
      render :error, status: :bad_request
    end

    def string_param(name)
      value = params[name]
      value if value.is_a?(String) && value.present?
    end
  end
end
