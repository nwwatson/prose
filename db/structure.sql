CREATE TABLE IF NOT EXISTS "schema_migrations" ("version" varchar NOT NULL PRIMARY KEY);
CREATE TABLE IF NOT EXISTS "ar_internal_metadata" ("key" varchar NOT NULL PRIMARY KEY, "value" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE TABLE IF NOT EXISTS "sessions" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "user_id" integer NOT NULL, "token" varchar NOT NULL, "ip_address" varchar, "user_agent" varchar, "expires_at" datetime(6) NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_758836b4f0"
FOREIGN KEY ("user_id")
  REFERENCES "users" ("id")
);
CREATE INDEX "index_sessions_on_user_id" ON "sessions" ("user_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_sessions_on_token" ON "sessions" ("token") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "active_storage_blobs" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "key" varchar NOT NULL, "filename" varchar NOT NULL, "content_type" varchar, "metadata" text, "service_name" varchar NOT NULL, "byte_size" bigint NOT NULL, "checksum" varchar, "created_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_active_storage_blobs_on_key" ON "active_storage_blobs" ("key") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "active_storage_attachments" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar NOT NULL, "record_type" varchar NOT NULL, "record_id" bigint NOT NULL, "blob_id" bigint NOT NULL, "created_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_c3b3935057"
FOREIGN KEY ("blob_id")
  REFERENCES "active_storage_blobs" ("id")
);
CREATE INDEX "index_active_storage_attachments_on_blob_id" ON "active_storage_attachments" ("blob_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_active_storage_attachments_uniqueness" ON "active_storage_attachments" ("record_type", "record_id", "name", "blob_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "active_storage_variant_records" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "blob_id" bigint NOT NULL, "variation_digest" varchar NOT NULL, CONSTRAINT "fk_rails_993965df05"
FOREIGN KEY ("blob_id")
  REFERENCES "active_storage_blobs" ("id")
);
CREATE UNIQUE INDEX "index_active_storage_variant_records_uniqueness" ON "active_storage_variant_records" ("blob_id", "variation_digest") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "action_text_rich_texts" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar NOT NULL, "body" text, "record_type" varchar NOT NULL, "record_id" bigint NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_action_text_rich_texts_uniqueness" ON "action_text_rich_texts" ("record_type", "record_id", "name") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "categories" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar NOT NULL, "slug" varchar NOT NULL, "description" text, "position" integer DEFAULT 0 NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_categories_on_slug" ON "categories" ("slug") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "tags" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar NOT NULL, "slug" varchar NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_tags_on_slug" ON "tags" ("slug") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "post_tags" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "post_id" integer NOT NULL, "tag_id" integer NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_fdf74b486b"
FOREIGN KEY ("post_id")
  REFERENCES "posts" ("id")
, CONSTRAINT "fk_rails_c9d8c5063e"
FOREIGN KEY ("tag_id")
  REFERENCES "tags" ("id")
);
CREATE INDEX "index_post_tags_on_tag_id" ON "post_tags" ("tag_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_post_tags_on_post_id_and_tag_id" ON "post_tags" ("post_id", "tag_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "post_views" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "post_id" integer NOT NULL, "ip_hash" varchar, "user_agent" varchar, "referrer" varchar, "source" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "referrer_domain" varchar /*application='Prose'*/, "utm_source" varchar /*application='Prose'*/, "utm_medium" varchar /*application='Prose'*/, "utm_campaign" varchar /*application='Prose'*/, CONSTRAINT "fk_rails_f2f2d28c2c"
FOREIGN KEY ("post_id")
  REFERENCES "posts" ("id")
);
CREATE INDEX "index_post_views_on_created_at" ON "post_views" ("created_at") /*application='Prose'*/;
CREATE INDEX "index_post_views_on_post_id_and_created_at" ON "post_views" ("post_id", "created_at") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "identities" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar NOT NULL, "handle" varchar, "settings" json DEFAULT '{}', "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "bio" text /*application='Prose'*/, "website_url" varchar /*application='Prose'*/, "twitter_handle" varchar /*application='Prose'*/, "github_handle" varchar /*application='Prose'*/);
CREATE UNIQUE INDEX "index_identities_on_handle" ON "identities" ("handle") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "comments" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "post_id" integer NOT NULL, "parent_comment_id" integer, "body" text NOT NULL, "approved" boolean DEFAULT TRUE NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "identity_id" integer NOT NULL, "edited_at" datetime(6) /*application='Prose'*/, "deleted_at" datetime(6) /*application='Prose'*/, "notify_on_reply" boolean DEFAULT FALSE NOT NULL /*application='Prose'*/, "activitypub_uri" varchar /*application='Prose'*/, CONSTRAINT "fk_rails_2530bf1cd4"
FOREIGN KEY ("identity_id")
  REFERENCES "identities" ("id")
, CONSTRAINT "fk_rails_2fd19c0db7"
FOREIGN KEY ("post_id")
  REFERENCES "posts" ("id")
, CONSTRAINT "fk_rails_da28d53ee7"
FOREIGN KEY ("parent_comment_id")
  REFERENCES "comments" ("id")
);
CREATE INDEX "index_comments_on_post_id" ON "comments" ("post_id") /*application='Prose'*/;
CREATE INDEX "index_comments_on_parent_comment_id" ON "comments" ("parent_comment_id") /*application='Prose'*/;
CREATE INDEX "index_comments_on_identity_id" ON "comments" ("identity_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "loves" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "post_id" integer NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "identity_id" integer NOT NULL, CONSTRAINT "fk_rails_398ba21e55"
FOREIGN KEY ("identity_id")
  REFERENCES "identities" ("id")
, CONSTRAINT "fk_rails_c2ec4c8c1b"
FOREIGN KEY ("post_id")
  REFERENCES "posts" ("id")
);
CREATE INDEX "index_loves_on_identity_id" ON "loves" ("identity_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_loves_on_post_id_and_identity_id" ON "loves" ("post_id", "identity_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "users" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "email" varchar NOT NULL, "password_digest" varchar NOT NULL, "role" integer DEFAULT 1 NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "identity_id" integer NOT NULL, CONSTRAINT "fk_rails_2f296ee649"
FOREIGN KEY ("identity_id")
  REFERENCES "identities" ("id")
);
CREATE UNIQUE INDEX "index_users_on_email" ON "users" ("email") /*application='Prose'*/;
CREATE INDEX "index_users_on_identity_id" ON "users" ("identity_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "site_settings" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "site_name" varchar DEFAULT 'Prose' NOT NULL, "site_description" text DEFAULT '', "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "heading_font" varchar DEFAULT 'Playfair Display' /*application='Prose'*/, "subtitle_font" varchar DEFAULT 'Source Serif 4' /*application='Prose'*/, "body_font" varchar DEFAULT 'Source Serif 4' /*application='Prose'*/, "heading_font_size" decimal(4,2) DEFAULT 2.25 /*application='Prose'*/, "subtitle_font_size" decimal(4,2) DEFAULT 1.25 /*application='Prose'*/, "body_font_size" decimal(4,2) DEFAULT 1.13 /*application='Prose'*/, "claude_api_key" varchar /*application='Prose'*/, "gemini_api_key" varchar /*application='Prose'*/, "ai_model" varchar DEFAULT 'claude-sonnet-5-5' /*application='Prose'*/, "ai_max_tokens" integer DEFAULT 4096 /*application='Prose'*/, "openai_api_key" varchar /*application='Prose'*/, "image_model" varchar DEFAULT 'gemini-nano-banana-2.1' /*application='Prose'*/, "background_color" varchar DEFAULT 'cream' /*application='Prose'*/, "dark_theme" varchar DEFAULT 'midnight' /*application='Prose'*/, "dark_bg_color" varchar DEFAULT '#1a1a2e' /*application='Prose'*/, "dark_text_color" varchar DEFAULT '#e0def4' /*application='Prose'*/, "dark_accent_color" varchar DEFAULT '#7ba4cc' /*application='Prose'*/, "email_provider" varchar DEFAULT 'smtp' /*application='Prose'*/, "sendgrid_api_key" varchar /*application='Prose'*/, "email_accent_color" varchar DEFAULT '#18181b' /*application='Prose'*/, "email_background_color" varchar DEFAULT '#f4f4f5' /*application='Prose'*/, "email_body_text_color" varchar DEFAULT '#3f3f46' /*application='Prose'*/, "email_heading_color" varchar DEFAULT '#18181b' /*application='Prose'*/, "email_font_family" varchar DEFAULT 'system' /*application='Prose'*/, "email_footer_text" text DEFAULT '' /*application='Prose'*/, "email_preheader_text" varchar DEFAULT '' /*application='Prose'*/, "email_social_twitter" varchar /*application='Prose'*/, "email_social_github" varchar /*application='Prose'*/, "email_social_linkedin" varchar /*application='Prose'*/, "email_social_website" varchar /*application='Prose'*/, "email_default_template" varchar DEFAULT 'minimal' /*application='Prose'*/, "locale" varchar DEFAULT 'en' NOT NULL /*application='Prose'*/, "block_crawlers" boolean DEFAULT FALSE NOT NULL /*application='Prose'*/, "theme_mode" varchar DEFAULT 'visitor_choice' NOT NULL /*application='Prose'*/, "stripe_secret_key" varchar /*application='Prose'*/, "stripe_publishable_key" varchar /*application='Prose'*/, "stripe_webhook_secret" varchar /*application='Prose'*/, "payments_currency" varchar DEFAULT 'usd' /*application='Prose'*/, "activitypub_enabled" boolean DEFAULT FALSE NOT NULL /*application='Prose'*/, "activitypub_username" varchar DEFAULT 'blog' NOT NULL /*application='Prose'*/, "activitypub_private_key" text /*application='Prose'*/, "activitypub_public_key" text /*application='Prose'*/);
CREATE TABLE IF NOT EXISTS "ruby_llm_models" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "model_id" varchar NOT NULL, "name" varchar NOT NULL, "provider" varchar NOT NULL, "family" varchar, "model_created_at" datetime(6), "context_window" integer, "max_output_tokens" integer, "knowledge_cutoff" date, "modalities" json DEFAULT '{}', "capabilities" json DEFAULT '[]', "pricing" json DEFAULT '{}', "metadata" json DEFAULT '{}', "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "unlisted_at" datetime(6) /*application='Prose'*/);
CREATE TABLE IF NOT EXISTS "x_posts" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "url" varchar NOT NULL, "embed_html" text, "author_name" varchar, "author_username" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_x_posts_on_url" ON "x_posts" ("url") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "youtube_videos" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "url" varchar NOT NULL, "video_id" varchar NOT NULL, "title" varchar, "author_name" varchar, "thumbnail_url" text, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_youtube_videos_on_url" ON "youtube_videos" ("url") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "subscribers" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "email" varchar NOT NULL, "confirmed_at" datetime(6), "auth_token" varchar, "auth_token_sent_at" datetime(6), "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "identity_id" integer NOT NULL, "source_post_id" integer, "unsubscribed_at" datetime(6) /*application='Prose'*/, "email_frequency" integer DEFAULT 0 NOT NULL /*application='Prose'*/, "last_digest_at" datetime(6) /*application='Prose'*/, CONSTRAINT "fk_rails_5fff778d93"
FOREIGN KEY ("identity_id")
  REFERENCES "identities" ("id")
, CONSTRAINT "fk_rails_f1d772a46a"
FOREIGN KEY ("source_post_id")
  REFERENCES "posts" ("id")
);
CREATE UNIQUE INDEX "index_subscribers_on_email" ON "subscribers" ("email") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_subscribers_on_auth_token" ON "subscribers" ("auth_token") /*application='Prose'*/;
CREATE INDEX "index_subscribers_on_identity_id" ON "subscribers" ("identity_id") /*application='Prose'*/;
CREATE INDEX "index_subscribers_on_source_post_id" ON "subscribers" ("source_post_id") /*application='Prose'*/;
CREATE INDEX "index_subscribers_on_email_frequency" ON "subscribers" ("email_frequency") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "oauth_clients" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "client_id" varchar NOT NULL, "name" varchar NOT NULL, "redirect_uris" json DEFAULT '[]' NOT NULL, "registration_type" integer DEFAULT 0 NOT NULL, "metadata_fetched_at" datetime(6), "last_used_at" datetime(6), "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_oauth_clients_on_client_id" ON "oauth_clients" ("client_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "api_tokens" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "user_id" integer NOT NULL, "name" varchar NOT NULL, "token_digest" varchar NOT NULL, "token_prefix" varchar NOT NULL, "last_used_at" datetime(6), "last_used_ip" varchar, "revoked_at" datetime(6), "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "oauth_client_id" integer, "expires_at" datetime(6) /*application='Prose'*/, "refresh_token_digest" varchar /*application='Prose'*/, "refresh_token_expires_at" datetime(6) /*application='Prose'*/, "resource" varchar /*application='Prose'*/, CONSTRAINT "fk_rails_f16b5e0447"
FOREIGN KEY ("user_id")
  REFERENCES "users" ("id")
, CONSTRAINT "fk_rails_7d3d3df8bd"
FOREIGN KEY ("oauth_client_id")
  REFERENCES "oauth_clients" ("id")
);
CREATE INDEX "index_api_tokens_on_user_id" ON "api_tokens" ("user_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_api_tokens_on_token_digest" ON "api_tokens" ("token_digest") /*application='Prose'*/;
CREATE INDEX "index_api_tokens_on_oauth_client_id" ON "api_tokens" ("oauth_client_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_api_tokens_on_refresh_token_digest" ON "api_tokens" ("refresh_token_digest") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "oauth_authorization_codes" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "oauth_client_id" integer NOT NULL, "user_id" integer NOT NULL, "code_digest" varchar NOT NULL, "redirect_uri" varchar NOT NULL, "code_challenge" varchar NOT NULL, "resource" varchar, "expires_at" datetime(6) NOT NULL, "used_at" datetime(6), "api_token_id" integer, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_46f7342106"
FOREIGN KEY ("oauth_client_id")
  REFERENCES "oauth_clients" ("id")
, CONSTRAINT "fk_rails_2df019e87a"
FOREIGN KEY ("user_id")
  REFERENCES "users" ("id")
, CONSTRAINT "fk_rails_9fd4d94a46"
FOREIGN KEY ("api_token_id")
  REFERENCES "api_tokens" ("id")
 ON DELETE SET NULL);
CREATE INDEX "index_oauth_authorization_codes_on_oauth_client_id" ON "oauth_authorization_codes" ("oauth_client_id") /*application='Prose'*/;
CREATE INDEX "index_oauth_authorization_codes_on_user_id" ON "oauth_authorization_codes" ("user_id") /*application='Prose'*/;
CREATE INDEX "index_oauth_authorization_codes_on_api_token_id" ON "oauth_authorization_codes" ("api_token_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_oauth_authorization_codes_on_code_digest" ON "oauth_authorization_codes" ("code_digest") /*application='Prose'*/;
CREATE INDEX "index_oauth_authorization_codes_on_expires_at" ON "oauth_authorization_codes" ("expires_at") /*application='Prose'*/;
CREATE VIRTUAL TABLE posts_fts USING fts5(
  title,
  subtitle,
  body_plain,
  content='posts',
  content_rowid='id'
)
/* posts_fts(title,subtitle,body_plain) */;
CREATE TABLE IF NOT EXISTS "newsletter_deliveries" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "newsletter_id" integer NOT NULL, "subscriber_id" integer NOT NULL, "sent_at" datetime(6), "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "opened_at" datetime(6) /*application='Prose'*/, "clicked_at" datetime(6) /*application='Prose'*/, "bounced_at" datetime(6) /*application='Prose'*/, "open_count" integer DEFAULT 0 /*application='Prose'*/, CONSTRAINT "fk_rails_216f0edfce"
FOREIGN KEY ("newsletter_id")
  REFERENCES "newsletters" ("id")
, CONSTRAINT "fk_rails_0f2fe1dbbe"
FOREIGN KEY ("subscriber_id")
  REFERENCES "subscribers" ("id")
);
CREATE INDEX "index_newsletter_deliveries_on_subscriber_id" ON "newsletter_deliveries" ("subscriber_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_newsletter_deliveries_on_newsletter_id_and_subscriber_id" ON "newsletter_deliveries" ("newsletter_id", "subscriber_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "pages" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "title" varchar NOT NULL, "slug" varchar NOT NULL, "status" integer DEFAULT 0 NOT NULL, "meta_description" text, "published_at" datetime(6), "user_id" integer NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_84a58494eb"
FOREIGN KEY ("user_id")
  REFERENCES "users" ("id")
);
CREATE INDEX "index_pages_on_user_id" ON "pages" ("user_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_pages_on_slug" ON "pages" ("slug") /*application='Prose'*/;
CREATE INDEX "index_pages_on_status" ON "pages" ("status") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "passkeys" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "user_id" integer NOT NULL, "credential_id" varchar NOT NULL, "public_key" varchar NOT NULL, "name" varchar NOT NULL, "sign_count" integer DEFAULT 0 NOT NULL, "last_used_at" datetime(6), "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_902db11bce"
FOREIGN KEY ("user_id")
  REFERENCES "users" ("id")
);
CREATE INDEX "index_passkeys_on_user_id" ON "passkeys" ("user_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_passkeys_on_credential_id" ON "passkeys" ("credential_id") /*application='Prose'*/;
CREATE INDEX "index_post_views_on_referrer_domain" ON "post_views" ("referrer_domain") /*application='Prose'*/;
CREATE INDEX "index_post_views_on_utm_source" ON "post_views" ("utm_source") /*application='Prose'*/;
CREATE INDEX "index_post_views_on_utm_campaign" ON "post_views" ("utm_campaign") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "subscriber_labels" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar NOT NULL, "color" varchar DEFAULT '#6B7280' NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_subscriber_labels_on_name" ON "subscriber_labels" ("name") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "subscriber_labelings" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "subscriber_id" integer NOT NULL, "subscriber_label_id" integer NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_8124998c69"
FOREIGN KEY ("subscriber_id")
  REFERENCES "subscribers" ("id")
, CONSTRAINT "fk_rails_61edd4dd7d"
FOREIGN KEY ("subscriber_label_id")
  REFERENCES "subscriber_labels" ("id")
);
CREATE INDEX "index_subscriber_labelings_on_subscriber_label_id" ON "subscriber_labelings" ("subscriber_label_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "idx_subscriber_labelings_uniqueness" ON "subscriber_labelings" ("subscriber_id", "subscriber_label_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "segments" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar NOT NULL, "description" text, "filter_criteria" json DEFAULT '{}' NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE TABLE IF NOT EXISTS "newsletters" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "title" varchar NOT NULL, "status" integer DEFAULT 0 NOT NULL, "sent_at" datetime(6), "scheduled_for" datetime(6), "recipients_count" integer DEFAULT 0, "user_id" integer NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "template" varchar, "accent_color" varchar, "preheader_text" varchar, "segment_id" integer, "mailing_list_id" integer, CONSTRAINT "fk_rails_99b32dc07a"
FOREIGN KEY ("segment_id")
  REFERENCES "segments" ("id")
, CONSTRAINT "fk_rails_e6829818c0"
FOREIGN KEY ("user_id")
  REFERENCES "users" ("id")
, CONSTRAINT "fk_rails_42990fb36b"
FOREIGN KEY ("mailing_list_id")
  REFERENCES "mailing_lists" ("id")
);
CREATE INDEX "index_newsletters_on_user_id" ON "newsletters" ("user_id") /*application='Prose'*/;
CREATE INDEX "index_newsletters_on_status" ON "newsletters" ("status") /*application='Prose'*/;
CREATE INDEX "index_newsletters_on_scheduled_for" ON "newsletters" ("scheduled_for") /*application='Prose'*/;
CREATE INDEX "index_newsletters_on_segment_id" ON "newsletters" ("segment_id") /*application='Prose'*/;
CREATE INDEX "index_newsletters_on_mailing_list_id" ON "newsletters" ("mailing_list_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "post_versions" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "post_id" integer NOT NULL, "user_id" integer NOT NULL, "version_number" integer NOT NULL, "title" varchar NOT NULL, "subtitle" varchar, "content_html" text, "body_plain" text, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_5f7c4b6bbb"
FOREIGN KEY ("post_id")
  REFERENCES "posts" ("id")
, CONSTRAINT "fk_rails_77830a0f52"
FOREIGN KEY ("user_id")
  REFERENCES "users" ("id")
);
CREATE INDEX "index_post_versions_on_user_id" ON "post_versions" ("user_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_post_versions_on_post_id_and_version_number" ON "post_versions" ("post_id", "version_number") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "membership_tiers" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar NOT NULL, "description" text, "price_cents" integer NOT NULL, "currency" varchar DEFAULT 'usd' NOT NULL, "interval" integer DEFAULT 0 NOT NULL, "stripe_price_id" varchar, "stripe_product_id" varchar, "active" boolean DEFAULT TRUE NOT NULL, "position" integer DEFAULT 0 NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE INDEX "index_membership_tiers_on_active" ON "membership_tiers" ("active") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_membership_tiers_on_stripe_price_id" ON "membership_tiers" ("stripe_price_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_membership_tiers_on_stripe_product_id" ON "membership_tiers" ("stripe_product_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "memberships" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "subscriber_id" integer NOT NULL, "membership_tier_id" integer NOT NULL, "stripe_subscription_id" varchar, "stripe_customer_id" varchar, "status" integer DEFAULT 0 NOT NULL, "current_period_start" datetime(6), "current_period_end" datetime(6), "canceled_at" datetime(6), "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_97849bc7c6"
FOREIGN KEY ("subscriber_id")
  REFERENCES "subscribers" ("id")
, CONSTRAINT "fk_rails_8cd7a9ff0f"
FOREIGN KEY ("membership_tier_id")
  REFERENCES "membership_tiers" ("id")
);
CREATE INDEX "index_memberships_on_subscriber_id" ON "memberships" ("subscriber_id") /*application='Prose'*/;
CREATE INDEX "index_memberships_on_membership_tier_id" ON "memberships" ("membership_tier_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_memberships_on_stripe_subscription_id" ON "memberships" ("stripe_subscription_id") /*application='Prose'*/;
CREATE INDEX "index_memberships_on_stripe_customer_id" ON "memberships" ("stripe_customer_id") /*application='Prose'*/;
CREATE INDEX "index_memberships_on_status" ON "memberships" ("status") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "posts" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "title" varchar NOT NULL, "subtitle" varchar, "slug" varchar NOT NULL, "status" integer DEFAULT 0 NOT NULL, "published_at" datetime(6), "featured" boolean DEFAULT FALSE NOT NULL, "reading_time_minutes" integer DEFAULT 0, "category_id" integer, "user_id" integer NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "loves_count" integer DEFAULT 0 NOT NULL, "meta_description" text, "body_plain" text, "show_toc" boolean DEFAULT FALSE NOT NULL, "visibility" integer DEFAULT 0 NOT NULL, "subscribers_notified_at" datetime(6) /*application=\x27Prose\x27*/, "revised_at" datetime(6) /*application=\x27Prose\x27*/, CONSTRAINT "fk_rails_9b1b26f040"
FOREIGN KEY ("category_id")
  REFERENCES "categories" ("id")
, CONSTRAINT "fk_rails_5b5ddfd518"
FOREIGN KEY ("user_id")
  REFERENCES "users" ("id")
);
CREATE INDEX "index_posts_on_category_id" ON "posts" ("category_id") /*application='Prose'*/;
CREATE INDEX "index_posts_on_user_id" ON "posts" ("user_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_posts_on_slug" ON "posts" ("slug") /*application='Prose'*/;
CREATE INDEX "index_posts_on_published_at" ON "posts" ("published_at") /*application='Prose'*/;
CREATE TRIGGER posts_fts_insert AFTER INSERT ON posts BEGIN
  INSERT INTO posts_fts(rowid, title, subtitle, body_plain)
  VALUES (NEW.id, NEW.title, NEW.subtitle, NEW.body_plain);
END;
CREATE TRIGGER posts_fts_delete AFTER DELETE ON posts BEGIN
  INSERT INTO posts_fts(posts_fts, rowid, title, subtitle, body_plain)
  VALUES ('delete', OLD.id, OLD.title, OLD.subtitle, OLD.body_plain);
END;
CREATE TRIGGER posts_fts_update AFTER UPDATE ON posts
WHEN OLD.title IS NOT NEW.title OR OLD.subtitle IS NOT NEW.subtitle OR OLD.body_plain IS NOT NEW.body_plain
BEGIN
  INSERT INTO posts_fts(posts_fts, rowid, title, subtitle, body_plain)
  VALUES ('delete', OLD.id, OLD.title, OLD.subtitle, OLD.body_plain);
  INSERT INTO posts_fts(rowid, title, subtitle, body_plain)
  VALUES (NEW.id, NEW.title, NEW.subtitle, NEW.body_plain);
END;
CREATE INDEX "index_posts_on_status_and_published_at" ON "posts" ("status", "published_at") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "webhooks" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "url" varchar NOT NULL, "events" json DEFAULT '[]' NOT NULL, "signing_secret" varchar, "active" boolean DEFAULT TRUE NOT NULL, "consecutive_failures" integer DEFAULT 0 NOT NULL, "last_triggered_at" datetime(6), "last_response_code" integer, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE TABLE IF NOT EXISTS "webhook_deliveries" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "webhook_id" integer NOT NULL, "event" varchar NOT NULL, "payload" json DEFAULT '{}' NOT NULL, "response_code" integer, "success" boolean DEFAULT FALSE NOT NULL, "error_message" text, "attempted_at" datetime(6) NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_bed195a05d"
FOREIGN KEY ("webhook_id")
  REFERENCES "webhooks" ("id")
);
CREATE INDEX "index_webhook_deliveries_on_webhook_id_and_attempted_at" ON "webhook_deliveries" ("webhook_id", "attempted_at") /*application='Prose'*/;
CREATE TABLE "exports" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "user_id" integer NOT NULL, "format" integer DEFAULT 0 NOT NULL, "status" integer DEFAULT 0 NOT NULL, "error_message" text, "completed_at" datetime(6), "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_26b155474a"
FOREIGN KEY ("user_id")
  REFERENCES "users" ("id")
);
CREATE INDEX "index_exports_on_user_id" ON "exports" ("user_id") /*application='Prose'*/;
CREATE INDEX "index_exports_on_created_at" ON "exports" ("created_at") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "fediverse_actors" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "uri" varchar NOT NULL, "inbox_url" varchar, "shared_inbox_url" varchar, "key_id" varchar, "public_key_pem" text, "username" varchar, "name" varchar, "profile_url" varchar, "followed_at" datetime(6), "fetched_at" datetime(6), "identity_id" integer, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_d436d48c4f"
FOREIGN KEY ("identity_id")
  REFERENCES "identities" ("id")
);
CREATE INDEX "index_fediverse_actors_on_identity_id" ON "fediverse_actors" ("identity_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_fediverse_actors_on_uri" ON "fediverse_actors" ("uri") /*application='Prose'*/;
CREATE INDEX "index_fediverse_actors_on_key_id" ON "fediverse_actors" ("key_id") /*application='Prose'*/;
CREATE INDEX "index_fediverse_actors_on_followed_at" ON "fediverse_actors" ("followed_at") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "fediverse_likes" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "post_id" integer NOT NULL, "fediverse_actor_id" integer NOT NULL, "activity_uri" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_0eeb8247ae"
FOREIGN KEY ("post_id")
  REFERENCES "posts" ("id")
, CONSTRAINT "fk_rails_ca1b34db5a"
FOREIGN KEY ("fediverse_actor_id")
  REFERENCES "fediverse_actors" ("id")
);
CREATE INDEX "index_fediverse_likes_on_fediverse_actor_id" ON "fediverse_likes" ("fediverse_actor_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_fediverse_likes_on_post_id_and_fediverse_actor_id" ON "fediverse_likes" ("post_id", "fediverse_actor_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_comments_on_activitypub_uri" ON "comments" ("activitypub_uri") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "navigation_items" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "label" varchar NOT NULL, "url" varchar NOT NULL, "location" integer DEFAULT 0 NOT NULL, "position" integer DEFAULT 0 NOT NULL, "open_in_new_tab" boolean DEFAULT FALSE NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE INDEX "index_navigation_items_on_location_and_position" ON "navigation_items" ("location", "position") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "reading_list_items" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "identity_id" integer NOT NULL, "post_id" integer NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_6512cacd84"
FOREIGN KEY ("identity_id")
  REFERENCES "identities" ("id")
, CONSTRAINT "fk_rails_5a6f280c53"
FOREIGN KEY ("post_id")
  REFERENCES "posts" ("id")
);
CREATE INDEX "index_reading_list_items_on_post_id" ON "reading_list_items" ("post_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_reading_list_items_on_identity_id_and_post_id" ON "reading_list_items" ("identity_id", "post_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "mailing_lists" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar NOT NULL, "slug" varchar NOT NULL, "description" text, "frequency" varchar, "active" boolean DEFAULT TRUE NOT NULL, "subscribe_by_default" boolean DEFAULT FALSE NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_mailing_lists_on_slug" ON "mailing_lists" ("slug") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "mailing_list_subscriptions" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "mailing_list_id" integer NOT NULL, "subscriber_id" integer NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_f5aa393b7e"
FOREIGN KEY ("mailing_list_id")
  REFERENCES "mailing_lists" ("id")
, CONSTRAINT "fk_rails_30e5c652d3"
FOREIGN KEY ("subscriber_id")
  REFERENCES "subscribers" ("id")
);
CREATE INDEX "index_mailing_list_subscriptions_on_mailing_list_id" ON "mailing_list_subscriptions" ("mailing_list_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "idx_on_subscriber_id_mailing_list_id_cd25a5e438" ON "mailing_list_subscriptions" ("subscriber_id", "mailing_list_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "mailing_list_posts" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "mailing_list_id" integer NOT NULL, "post_id" integer NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_7145fa6681"
FOREIGN KEY ("mailing_list_id")
  REFERENCES "mailing_lists" ("id")
, CONSTRAINT "fk_rails_b28c8aab16"
FOREIGN KEY ("post_id")
  REFERENCES "posts" ("id")
);
CREATE INDEX "index_mailing_list_posts_on_mailing_list_id" ON "mailing_list_posts" ("mailing_list_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_mailing_list_posts_on_post_id_and_mailing_list_id" ON "mailing_list_posts" ("post_id", "mailing_list_id") /*application='Prose'*/;
CREATE INDEX "index_ruby_llm_models_on_family" ON "ruby_llm_models" ("family") /*application='Prose'*/;
CREATE INDEX "index_ruby_llm_models_on_provider" ON "ruby_llm_models" ("provider") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_ruby_llm_models_on_provider_and_model_id" ON "ruby_llm_models" ("provider", "model_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "ruby_llm_batches" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "provider_batch_id" varchar NOT NULL, "provider" varchar NOT NULL, "status" varchar NOT NULL, "raw_status" varchar, "completed" boolean DEFAULT FALSE NOT NULL, "chat_type" varchar, "batch_protocol" varchar, "chat_ids" json DEFAULT '[]', "request_counts" json, "reported_cost" json, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_ruby_llm_batches_on_provider_and_provider_batch_id" ON "ruby_llm_batches" ("provider", "provider_batch_id") /*application='Prose'*/;
CREATE INDEX "index_ruby_llm_batches_on_status" ON "ruby_llm_batches" ("status") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "chats" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "ruby_llm_model_id" integer, "post_id" integer, "user_id" integer, "conversation_type" varchar DEFAULT 'chat' NOT NULL, "cancelled" boolean DEFAULT FALSE NOT NULL, "claim_token" varchar /*application='Prose'*/, "claimed_until" datetime(6) /*application='Prose'*/, CONSTRAINT "fk_rails_b19b85f418"
FOREIGN KEY ("post_id")
  REFERENCES "posts" ("id")
, CONSTRAINT "fk_rails_d8a12df187"
FOREIGN KEY ("ruby_llm_model_id")
  REFERENCES "ruby_llm_models" ("id")
, CONSTRAINT "fk_rails_e555f43151"
FOREIGN KEY ("user_id")
  REFERENCES "users" ("id")
);
CREATE INDEX "index_chats_on_user_id" ON "chats" ("user_id") /*application='Prose'*/;
CREATE INDEX "index_chats_on_post_id_and_user_id_and_conversation_type" ON "chats" ("post_id", "user_id", "conversation_type") /*application='Prose'*/;
CREATE INDEX "index_chats_on_ruby_llm_model_id" ON "chats" ("ruby_llm_model_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "ruby_llm_tool_calls" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tool_call_id" varchar NOT NULL, "name" varchar NOT NULL, "thought_signature" text, "arguments" json DEFAULT '{}', "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "message_id" integer NOT NULL, "message_type" varchar NOT NULL, "result_type" varchar, "result_id" integer, "approval" varchar, "remote" boolean DEFAULT FALSE NOT NULL, "mcp_state" json /*application='Prose'*/, "mcp_result" json /*application='Prose'*/, "provider_call_id" varchar /*application='Prose'*/, "namespace" varchar /*application='Prose'*/, "claimed_until" datetime(6) /*application='Prose'*/);
CREATE INDEX "index_ruby_llm_tool_calls_on_name" ON "ruby_llm_tool_calls" ("name") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_ruby_llm_tool_calls_on_tool_call_id" ON "ruby_llm_tool_calls" ("tool_call_id") /*application='Prose'*/;
CREATE INDEX "index_ruby_llm_tool_calls_on_message_type_and_message_id" ON "ruby_llm_tool_calls" ("message_type", "message_id") /*application='Prose'*/;
CREATE INDEX "index_ruby_llm_tool_calls_on_result_type_and_result_id" ON "ruby_llm_tool_calls" ("result_type", "result_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "messages" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "role" varchar NOT NULL, "content" text, "thinking_text" text, "thinking_signature" text, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "chat_id" integer NOT NULL, "cache_until_here" boolean DEFAULT FALSE NOT NULL, "finish_reason" varchar, "citations" json, "server_tool_calls" json, "raw_content" json, "raw_reasoning" json, "cache_ttl" varchar /*application='Prose'*/, "phase" varchar /*application='Prose'*/, "continuation" text /*application='Prose'*/, CONSTRAINT "fk_rails_0f670de7ba"
FOREIGN KEY ("chat_id")
  REFERENCES "chats" ("id")
);
CREATE INDEX "index_messages_on_chat_id" ON "messages" ("chat_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "ruby_llm_mcp_credentials" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "owner_type" varchar, "owner_id" bigint, "key" varchar NOT NULL, "data" text, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE INDEX "index_ruby_llm_mcp_credentials_on_owner" ON "ruby_llm_mcp_credentials" ("owner_type", "owner_id") /*application='Prose'*/;
CREATE UNIQUE INDEX "index_ruby_llm_mcp_credentials_on_key" ON "ruby_llm_mcp_credentials" ("key") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "ruby_llm_provider_files" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "blob_key" varchar NOT NULL, "provider" varchar NOT NULL, "account" varchar NOT NULL, "file_id" text NOT NULL, "expires_at" datetime(6), "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_ruby_llm_provider_files_uniqueness" ON "ruby_llm_provider_files" ("blob_key", "provider", "account") /*application='Prose'*/;
CREATE INDEX "index_chats_on_claimed_until" ON "chats" ("claimed_until") WHERE claim_token IS NOT NULL /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "ruby_llm_queued_messages" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "chat_type" varchar NOT NULL, "chat_id" bigint NOT NULL, "sender_type" varchar, "sender_id" bigint, "content" text, "steer" boolean DEFAULT TRUE NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE INDEX "index_ruby_llm_queued_messages_on_chat_type_and_chat_id" ON "ruby_llm_queued_messages" ("chat_type", "chat_id") /*application='Prose'*/;
CREATE INDEX "index_ruby_llm_queued_messages_on_sender_type_and_sender_id" ON "ruby_llm_queued_messages" ("sender_type", "sender_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "ruby_llm_chat_files" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "chat_type" varchar NOT NULL, "chat_id" bigint NOT NULL, "owner_type" varchar, "owner_id" bigint, "path" varchar NOT NULL, "content_type" varchar, "byte_size" bigint, "digest" varchar, "text" text, "read_digest" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE INDEX "index_ruby_llm_chat_files_on_chat_type_and_chat_id_and_path" ON "ruby_llm_chat_files" ("chat_type", "chat_id", "path") /*application='Prose'*/;
CREATE INDEX "index_ruby_llm_chat_files_on_owner_type_and_owner_id" ON "ruby_llm_chat_files" ("owner_type", "owner_id") /*application='Prose'*/;
CREATE TABLE IF NOT EXISTS "ruby_llm_usages" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "chat_type" varchar, "chat_id" integer, "message_type" varchar, "message_id" integer, "operation" varchar NOT NULL, "provider" varchar NOT NULL, "model" varchar NOT NULL, "status" varchar NOT NULL, "input_tokens" integer, "output_tokens" integer, "cache_read_tokens" integer, "cache_write_tokens" integer, "thinking_tokens" integer, "input_cost" decimal(16,10), "output_cost" decimal(16,10), "cache_read_cost" decimal(16,10), "cache_write_cost" decimal(16,10), "thinking_cost" decimal(16,10), "total_cost" decimal(16,10), "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "server_tool_use" json, "owner_type" varchar, "owner_id" bigint, "workflow_id" varchar, "workflow_name" varchar, "workflow_step_id" varchar, "workflow_step_name" varchar, "characters" integer, "audio_seconds" decimal(16,6), "search_units" integer, "characters_cost" decimal(16,10), "audio_seconds_cost" decimal(16,10), "search_units_cost" decimal(16,10), CONSTRAINT chk_rails_f50895962a CHECK (status IN ('pending', 'succeeded', 'failed', 'cancelled')), CONSTRAINT chk_rails_e83ed8b63c CHECK (operation IN ('chat', 'embedding', 'moderation', 'image', 'speech', 'transcription', 'ocr', 'rerank', 'judgment', 'video', 'research', 'code_execution')));
CREATE INDEX "index_ruby_llm_usages_on_chat_type_and_chat_id" ON "ruby_llm_usages" ("chat_type", "chat_id") /*application='Prose'*/;
CREATE INDEX "index_ruby_llm_usages_on_message_type_and_message_id" ON "ruby_llm_usages" ("message_type", "message_id") /*application='Prose'*/;
CREATE INDEX "index_ruby_llm_usages_on_status" ON "ruby_llm_usages" ("status") /*application='Prose'*/;
CREATE INDEX "index_ruby_llm_usages_on_owner" ON "ruby_llm_usages" ("owner_type", "owner_id") /*application='Prose'*/;
CREATE INDEX "index_ruby_llm_usages_on_workflow_id" ON "ruby_llm_usages" ("workflow_id") /*application='Prose'*/;
INSERT INTO "schema_migrations" (version) VALUES
('20261130223702'),
('20261130223700'),
('20261130223659'),
('20261126000000'),
('20261125200000'),
('20261125170000'),
('20261125160424'),
('20261125160420'),
('20261125160410'),
('20261125160324'),
('20261125160323'),
('20261125160322'),
('20260918130000'),
('20260918120002'),
('20260918120001'),
('20260918120000'),
('20260918010855'),
('20260917120129'),
('20260910155225'),
('20260910155224'),
('20260910010710'),
('20260910005605'),
('20260313202523'),
('20260313023242'),
('20260313023241'),
('20260313023240'),
('20260313023225'),
('20260312200000'),
('20260312123354'),
('20260311171612'),
('20260311160003'),
('20260311160002'),
('20260311160001'),
('20260311160000'),
('20260311142140'),
('20260224192846'),
('20260224183928'),
('20260224183914'),
('20260224135703'),
('20260224135457'),
('20260224135449'),
('20260224135424'),
('20260223200006'),
('20260223200005'),
('20260223200004'),
('20260223200003'),
('20260223200002'),
('20260223200001'),
('20260223200000'),
('20260223155833'),
('20260223000003'),
('20260223000002'),
('20260223000001'),
('20260221144107'),
('20260220192258'),
('20260220192218'),
('20260219222045'),
('20260219201804'),
('20260219015524'),
('20260219015523'),
('20260219015522'),
('20260219015521'),
('20260219015520'),
('20260219015519'),
('20260219015518'),
('20260219015517'),
('20260218211848'),
('20260218170100'),
('20260218170000'),
('20260218160100'),
('20260218160000'),
('20260218152710'),
('20260218151505'),
('20260218151433'),
('20260218151432'),
('20260218151032'),
('20260218150338'),
('20260218150337'),
('20260218150336'),
('20260218150331'),
('20260218150324'),
('20260218150323'),
('20260218145818'),
('20260218145802');

