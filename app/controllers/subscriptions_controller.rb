class SubscriptionsController < ApplicationController
  # Every request mails a sign-in link, so both the sender and the address are limited.
  rate_limit to: 30, within: 3.minutes, name: "ip", with: :render_rate_limited
  rate_limit to: 5, within: 15.minutes, name: "email", by: :email_digest, with: :render_rate_limited

  def create
    @subscriber = Subscriber.subscribe_or_sign_in!(email: params[:email], source_post_id: params[:source_post_id])

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to root_path, notice: t("flash.subscriptions.check_email") }
    end
  rescue ActiveRecord::RecordInvalid
    render_form_error t("flash.subscriptions.invalid_email")
  end

  private

  # The cache key: normalized as Subscriber does, and hashed so no address is
  # stored in the cache.
  def email_digest
    Digest::SHA256.hexdigest(params[:email].to_s.strip.downcase)
  end

  def render_rate_limited
    render_form_error t("flash.rate_limited"), status: :too_many_requests
  end

  # Turbo requests see +message+ in the form; others are sent home with it.
  def render_form_error(message, status: :ok)
    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.replace("subscription_form", partial: "subscriptions/form", locals: { error: message }), status: status }
      format.html { redirect_to root_path, alert: message }
    end
  end
end
