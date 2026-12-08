-- Unified Chat: Discord + Instagram message aggregation schema
-- PostgreSQL 14+
-- This schema stores normalized copies/references of messages. It does not bypass
-- platform permissions, retention rules, or API restrictions.

CREATE TABLE app_users (
  id BIGSERIAL PRIMARY KEY,
  display_name VARCHAR(120) NOT NULL,
  email VARCHAR(255) UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE platform_accounts (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  platform VARCHAR(20) NOT NULL CHECK (platform IN ('discord','instagram')),
  platform_user_id VARCHAR(255),
  account_label VARCHAR(160) NOT NULL,
  access_token_encrypted TEXT,
  refresh_token_encrypted TEXT,
  token_expires_at TIMESTAMPTZ,
  scopes TEXT[],
  connection_status VARCHAR(20) NOT NULL DEFAULT 'pending'
    CHECK (connection_status IN ('pending','connected','expired','revoked','error')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(user_id, platform, platform_user_id)
);

CREATE TABLE conversations (
  id BIGSERIAL PRIMARY KEY,
  platform_account_id BIGINT NOT NULL REFERENCES platform_accounts(id) ON DELETE CASCADE,
  platform VARCHAR(20) NOT NULL CHECK (platform IN ('discord','instagram')),
  external_conversation_id VARCHAR(255) NOT NULL,
  conversation_type VARCHAR(20) NOT NULL CHECK (conversation_type IN ('group','dm','channel')),
  title VARCHAR(255),
  avatar_url TEXT,
  last_message_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(platform_account_id, external_conversation_id)
);

CREATE TABLE conversation_members (
  conversation_id BIGINT NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  external_member_id VARCHAR(255) NOT NULL,
  display_name VARCHAR(160) NOT NULL,
  avatar_url TEXT,
  is_self BOOLEAN NOT NULL DEFAULT FALSE,
  PRIMARY KEY(conversation_id, external_member_id)
);

CREATE TABLE messages (
  id BIGSERIAL PRIMARY KEY,
  conversation_id BIGINT NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  external_message_id VARCHAR(255) NOT NULL,
  sender_external_id VARCHAR(255),
  sender_name VARCHAR(160),
  body TEXT,
  message_kind VARCHAR(30) NOT NULL DEFAULT 'text',
  attachment_metadata JSONB NOT NULL DEFAULT '[]'::jsonb,
  source_timestamp TIMESTAMPTZ,
  edited_at TIMESTAMPTZ,
  is_outgoing BOOLEAN NOT NULL DEFAULT FALSE,
  delivery_status VARCHAR(20) NOT NULL DEFAULT 'received'
    CHECK (delivery_status IN ('received','queued','sent','failed','unknown')),
  raw_metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(conversation_id, external_message_id)
);

CREATE TABLE read_states (
  user_id BIGINT NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  conversation_id BIGINT NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  last_read_message_id BIGINT REFERENCES messages(id) ON DELETE SET NULL,
  unread_count INTEGER NOT NULL DEFAULT 0 CHECK (unread_count >= 0),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY(user_id, conversation_id)
);

CREATE TABLE sync_cursors (
  platform_account_id BIGINT NOT NULL REFERENCES platform_accounts(id) ON DELETE CASCADE,
  resource_key VARCHAR(255) NOT NULL,
  cursor_value TEXT,
  last_synced_at TIMESTAMPTZ,
  last_error TEXT,
  PRIMARY KEY(platform_account_id, resource_key)
);

CREATE INDEX idx_conversations_account_last_message
  ON conversations(platform_account_id, last_message_at DESC);
CREATE INDEX idx_messages_conversation_timestamp
  ON messages(conversation_id, source_timestamp DESC);
CREATE INDEX idx_messages_body_search
  ON messages USING GIN (to_tsvector('simple', COALESCE(body,'')));

-- Security notes:
-- 1. Encrypt provider tokens with a managed key; never store plaintext tokens.
-- 2. Keep OAuth secrets and webhook verification secrets on the server only.
-- 3. Enforce per-user authorization on every query (e.g. PostgreSQL RLS).
-- 4. Implement provider-specific deletion, retention, and permission handling.
-- 5. Do not assume every platform message type can be synchronized or sent.
