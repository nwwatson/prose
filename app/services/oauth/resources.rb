module Oauth
  # The protected resources this Prose serves, for RFC 8707 `resource` checks and
  # RFC 9728 metadata. Built from the request, which is how a client reached us:
  # the MCP endpoint (the URL a connector is configured with) and the site root
  # for the REST API. A token for either works on both: they are one server.
  module Resources
    MCP_PATH = "/mcp"

    module_function

    def all(base_url)
      [ mcp(base_url), base_url ]
    end

    def mcp(base_url)
      base_url + MCP_PATH
    end

    # Clients may send the site root with a trailing slash.
    def normalize(resource)
      resource.to_s.delete_suffix("/")
    end
  end
end
