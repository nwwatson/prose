require "test_helper"

class Webhooks::SendgridControllerTest < ActionDispatch::IntegrationTest
  SIGNING_KEY = OpenSSL::PKey::EC.generate("prime256v1")

  setup do
    @original_key = ENV["SENDGRID_WEBHOOK_VERIFICATION_KEY"]
    ENV["SENDGRID_WEBHOOK_VERIFICATION_KEY"] = Base64.strict_encode64(SIGNING_KEY.public_to_der)
  end

  teardown { ENV["SENDGRID_WEBHOOK_VERIFICATION_KEY"] = @original_key }

  test "POST create processes events and returns 200" do
    delivery = newsletter_deliveries(:sent_to_confirmed)
    newsletter = delivery.newsletter
    subscriber = delivery.subscriber

    events = [ {
      "event" => "open",
      "unique_args" => { "newsletter_id" => newsletter.id.to_s, "subscriber_id" => subscriber.id.to_s }
    } ]

    post_signed events.to_json

    assert_response :ok
    assert_not_nil delivery.reload.opened_at
  end

  test "POST create returns 200 even for unknown events" do
    events = [ { "event" => "unknown", "unique_args" => { "newsletter_id" => "1", "subscriber_id" => "1" } } ]

    post_signed events.to_json

    assert_response :ok
  end

  test "POST create returns bad request for invalid JSON" do
    post_signed "not json"

    assert_response :bad_request
  end

  test "POST create handles bounce event" do
    delivery = newsletter_deliveries(:sent_to_confirmed)
    newsletter = delivery.newsletter
    subscriber = delivery.subscriber

    events = [ {
      "event" => "bounce",
      "unique_args" => { "newsletter_id" => newsletter.id.to_s, "subscriber_id" => subscriber.id.to_s }
    } ]

    post_signed events.to_json

    assert_response :ok
    assert_not_nil delivery.reload.bounced_at
  end

  test "POST create requires a configured verification key" do
    [ nil, "" ].each do |key|
      ENV["SENDGRID_WEBHOOK_VERIFICATION_KEY"] = key
      delivery = newsletter_deliveries(:sent_to_confirmed)

      post_signed open_event(delivery).to_json

      assert_response :unauthorized
      assert_nil delivery.reload.opened_at
    end
  end

  test "POST create requires a valid signature" do
    delivery = newsletter_deliveries(:sent_to_confirmed)

    post_signed open_event(delivery).to_json, key: OpenSSL::PKey::EC.generate("prime256v1")
    assert_response :unauthorized

    post webhooks_sendgrid_path, params: open_event(delivery).to_json, headers: { "Content-Type" => "application/json" }
    assert_response :unauthorized

    assert_nil delivery.reload.opened_at
  end

  private

  def open_event(delivery)
    [ { "event" => "open",
        "unique_args" => { "newsletter_id" => delivery.newsletter_id.to_s, "subscriber_id" => delivery.subscriber_id.to_s } } ]
  end

  def post_signed(body, key: SIGNING_KEY)
    timestamp = Time.current.to_i.to_s
    signature = Base64.strict_encode64(key.sign("SHA256", timestamp + body))

    post webhooks_sendgrid_path, params: body, headers: {
      "Content-Type" => "application/json",
      "X-Twilio-Email-Event-Webhook-Signature" => signature,
      "X-Twilio-Email-Event-Webhook-Timestamp" => timestamp
    }
  end
end
