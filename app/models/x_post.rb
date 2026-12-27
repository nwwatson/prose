class XPost < ApplicationRecord
  include OembedAttachable

  # The same posts paste_embed_controller.js recognizes, after normalize_url.
  URL_FORMAT = %r{\Ahttps?://x\.com/\w+/status/\d+\S*\z}

  validates :url, presence: true, uniqueness: true
  validates :url, format: { with: URL_FORMAT }, allow_blank: true

  def self.normalize_url(url)
    url.strip.gsub("twitter.com", "x.com").split("?").first
  end

  def self.valid_oembed_url?(url)
    url.to_s.match?(URL_FORMAT)
  end

  # False for a record saved before the URL format was validated.
  def linkable?
    self.class.valid_oembed_url?(url)
  end

  def oembed_endpoint
    "https://publish.twitter.com/oembed?url=#{CGI.escape(url)}&omit_script=true"
  end

  def apply_oembed(data)
    self.embed_html = data["html"]
    self.author_name = data["author_name"]
    self.author_username = data["author_url"]&.split("/")&.last
  end
end
