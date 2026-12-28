require "test_helper"

# The test cache is a null store, so these swap in a memory store to count.
class ApiRateLimitTest < ActionDispatch::IntegrationTest
  def with_counting_cache(&block)
    store = ActiveSupport::Cache::MemoryStore.new
    with_singleton_stub(Rails.cache, :increment, ->(*args, **kwargs) { store.increment(*args, **kwargs) }, &block)
  end

  def limit
    Api::TokenAuthenticatable::RATE_LIMIT_PER_TOKEN
  end

  test "each token has its own bucket behind one IP" do
    with_counting_cache do
      limit.times { get "/api/v1/posts", headers: api_auth_header }
      assert_response :success

      get "/api/v1/posts", headers: api_auth_header
      assert_response :too_many_requests

      get "/api/v1/posts", headers: api_auth_header(ApiHelper::WRITER_API_TOKEN)
      assert_response :success
    end
  end

  test "requests without a token are limited per IP" do
    with_counting_cache do
      limit.times { post "/mcp", params: mcp_request("initialize"), headers: MCP_HEADERS }
      assert_response :unauthorized

      post "/mcp", params: mcp_request("initialize"), headers: MCP_HEADERS
      assert_response :too_many_requests
    end
  end

  test "made-up tokens can't dodge the per-IP limit" do
    with_counting_cache do
      Api::TokenAuthenticatable::RATE_LIMIT_PER_IP.times do |i|
        get "/api/v1/posts", headers: api_auth_header("prose_fake_#{i}")
      end
      assert_response :unauthorized

      get "/api/v1/posts", headers: api_auth_header("prose_fake_next")
      assert_response :too_many_requests
    end
  end
end
