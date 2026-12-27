class Post < ApplicationRecord
  include Sluggable
  include Publishable
  include StatusTransitions
  include Searchable
  include Revisable
  include Discoverable
  include Versionable
  include Accessible
  include Webhookable
  include Federatable
  include Notifiable

  enum :status, { draft: 0, scheduled: 1, published: 2 }
  publishes_at :published_at, live_statuses: %i[published scheduled]

  belongs_to :user
  belongs_to :category, optional: true
  has_many :post_tags, dependent: :delete_all
  has_many :tags, through: :post_tags
  has_many :loves, dependent: :destroy
  has_many :reading_list_items, dependent: :delete_all
  has_many :comments, dependent: :destroy
  has_many :post_views, dependent: :delete_all
  has_many :attributed_subscribers, class_name: "Subscriber", foreign_key: :source_post_id, dependent: :nullify
  has_many :chats, dependent: :destroy
  has_rich_text :content
  has_one_attached :featured_image

  validates :title, presence: true
  validates :meta_description, length: { maximum: 160 }, allow_blank: true

  slugged_from :title, message: :url_safe_slug, to_param: true

  def loved_by?(identity)
    identity.present? && loves.exists?(identity: identity)
  end

  def threaded_comments
    comments.approved.top_level.includes(:identity, approved_replies: :identity)
  end

  def seo_description
    @seo_description ||= meta_description.presence || subtitle.presence || excerpt(155)
  end

  def excerpt(length = 300)
    body_plain.to_s.truncate(length)
  end

  scope :ready_to_publish, -> { scheduled.where(published_at: ..Time.current) }
  scope :featured, -> { where(featured: true) }
  scope :by_publication_date, -> { order(published_at: :desc) }
  scope :with_author, -> { includes(user: :identity) }
  # The posts +user+ may open and change in the admin, the REST API and MCP:
  # every post for an admin, their own for a writer.
  scope :editable_by, ->(user) { user.admin? ? all : where(user: user) }
  scope :for_listing, -> { with_author.includes(:category) }

  before_save :calculate_reading_time, if: :will_save_change_to_body_plain?

  private

  def calculate_reading_time
    text = body_plain.to_s
    words = text.split.size
    self.reading_time_minutes = [ (words / 238.0).ceil, 1 ].max
  end
end
