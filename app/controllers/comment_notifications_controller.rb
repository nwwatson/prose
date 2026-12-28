class CommentNotificationsController < ApplicationController
  before_action :set_comment_from_token

  # The link in reply emails. It only asks, because mail scanners follow links.
  def show
  end

  def destroy
    @comment.update!(notify_on_reply: false)
    redirect_to post_path(slug: @comment.post.slug), notice: t("flash.comment_notifications.unsubscribed")
  end

  private

  def set_comment_from_token
    @comment = Comment.find_by_notification_token(params[:token])
    redirect_to root_path, alert: t("flash.comment_notifications.invalid_link") unless @comment
  end
end
