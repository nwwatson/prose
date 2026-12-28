require "test_helper"

# The test environment's cache store counts nothing, so these tests count here.
class RateLimitsTest < ActionDispatch::IntegrationTest
  test "sign-in" do
    with_counted_requests do
      10.times { post admin_session_path, params: { email: "admin@example.com", password: "wrong" } }
      assert_response :unprocessable_entity

      post admin_session_path, params: { email: "admin@example.com", password: "P@ssw0rd!Strong1" }
      assert_redirected_to new_admin_session_path
      assert_equal I18n.t("flash.rate_limited"), flash[:alert]

      get new_admin_session_path
      assert_response :success
    end
  end

  test "passkey sign-in" do
    with_counted_requests do
      20.times { post admin_passkey_authentication_options_path }
      assert_response :success

      post admin_passkey_authentication_options_path
      assert_response :too_many_requests
      assert_equal I18n.t("flash.rate_limited"), response.parsed_body["error"]
    end
  end

  test "sign-in emails to one address, however it is written" do
    with_counted_requests do
      assert_enqueued_emails 5 do
        5.times { post subscriptions_path, params: { email: "subscriber@example.com" } }
        post subscriptions_path, params: { email: " Subscriber@Example.com " }
      end
      assert_redirected_to root_path
      assert_equal I18n.t("flash.rate_limited"), flash[:alert]

      post subscriptions_path, params: { email: "subscriber@example.com" }, as: :turbo_stream
      assert_response :too_many_requests
      assert_select "turbo-stream[target='subscription_form']"

      assert_enqueued_emails(1) { post subscriptions_path, params: { email: "someone-else@example.com" } }
    end
  end

  test "sign-in emails from one sender" do
    with_counted_requests do
      assert_enqueued_emails 30 do
        31.times { |n| post subscriptions_path, params: { email: "reader#{n}@example.com" } }
      end
    end
  end

  private

  def with_counted_requests(&block)
    counts = Hash.new(0)
    increment = ->(key, amount = 1, **) { counts[key] += amount }

    with_singleton_stub(ActionController::Base.cache_store, :increment, increment, &block)
  end
end
