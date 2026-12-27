class Tag < ApplicationRecord
  include Sluggable

  has_many :post_tags, dependent: :delete_all
  has_many :posts, through: :post_tags

  validates :name, presence: true, uniqueness: true

  slugged_from :name, uniquify: false, to_param: true

  def self.post_counts(posts = Post.all)
    PostTag.where(post_id: posts.select(:id)).group(:tag_id).count
  end
end
