require "test_helper"

class Subscriber::AuthenticatableTest < ActiveSupport::TestCase
  test "generate_auth_token! sets token and timestamp" do
    subscriber = subscribers(:confirmed)
    token = subscriber.generate_auth_token!
    assert token.present?
    assert subscriber.auth_token_sent_at.present?
  end

  test "assign_auth_token sets a token without saving" do
    subscriber = subscribers(:confirmed)

    assert_no_queries { subscriber.assign_auth_token }

    assert subscriber.auth_token.present?
    assert subscriber.auth_token_changed?
  end

  test "subscribing a new email writes the subscriber once, token included" do
    subscriber = nil
    writes = capture_writes("subscribers") do
      subscriber = Subscriber.subscribe_or_sign_in!(email: "once@example.com")
    end

    assert_equal 1, writes.size
    assert subscriber.reload.auth_token.present?
    assert_not subscriber.auth_token_expired?
  end

  test "consume_sign_in_token! with valid token returns true and clears token" do
    subscriber = subscribers(:with_token)
    result = subscriber.consume_sign_in_token!(subscriber.sign_in_token)
    assert result
    assert_nil subscriber.reload.auth_token
    assert_nil subscriber.auth_token_sent_at
  end

  test "consume_sign_in_token! with wrong token returns false" do
    subscriber = subscribers(:with_token)
    result = subscriber.consume_sign_in_token!("wrong_token")
    assert_not result
  end

  test "consume_sign_in_token! with expired token returns false" do
    subscriber = subscribers(:expired_token)
    result = subscriber.consume_sign_in_token!(subscriber.sign_in_token)
    assert_not result
  end

  test "auth_token_expired? returns true when token is old" do
    assert subscribers(:expired_token).auth_token_expired?
  end

  test "auth_token_expired? returns false when token is fresh" do
    assert_not subscribers(:with_token).auth_token_expired?
  end

  test "a sign-in token works once" do
    subscriber = subscribers(:confirmed)
    token = subscriber.generate_auth_token!

    assert subscriber.consume_sign_in_token!(token)
    assert_nil Subscriber.find_by_sign_in_token(token)
  end

  test "a new sign-in token replaces the previous one" do
    subscriber = subscribers(:confirmed)
    first = subscriber.generate_auth_token!
    second = subscriber.generate_auth_token!

    assert_nil Subscriber.find_by_sign_in_token(first)
    assert_equal subscriber, Subscriber.find_by_sign_in_token(second)
  end

  test "a sign-in token expires" do
    token = subscribers(:confirmed).generate_auth_token!

    travel Subscriber::TOKEN_EXPIRY + 1.minute do
      assert_nil Subscriber.find_by_sign_in_token(token)
    end
  end

  test "the stored auth_token is not a sign-in token" do
    assert_nil Subscriber.find_by_sign_in_token(subscribers(:with_token).auth_token)
  end
end
