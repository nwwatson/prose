# Deletes OAuth records nothing can use anymore: codes past their replay
# window, grants whose refresh token expired or that were revoked a week ago,
# and clients unused for 30 days that hold no grants. Registration is open to
# anyone, so this is also what keeps abandoned registrations from piling up.
class OauthCleanupJob < ApplicationJob
  queue_as :default

  REVOKED_GRANT_RETENTION = 7.days

  def perform
    OauthAuthorizationCode.purgeable.delete_all
    ApiToken.dead_oauth_grants(revoked_before: REVOKED_GRANT_RETENTION.ago).delete_all
    OauthClient.stale.find_each(&:destroy)
  end
end
