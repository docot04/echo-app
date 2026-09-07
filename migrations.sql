CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TYPE chat_type AS ENUM (
	'direct',
	'group'
);

CREATE TYPE member_role AS ENUM (
	'member',
	'admin',
	'owner'
);

-- BACKEND: store email and username as lowercase only
CREATE TABLE IF NOT EXISTS users (
	id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	username VARCHAR(50) NOT NULL UNIQUE,
	name VARCHAR(50) NOT NULL,
	email VARCHAR(255) NOT NULL UNIQUE,
	password_hash TEXT NOT NULL,
	password_salt TEXT NOT NULL,
	public_key TEXT NOT NULL,
	encrypted_private_key TEXT NOT NULL,
	encrypted_private_key_salt TEXT NOT NULL,
	encrypted_private_key_iv TEXT NOT NULL,
	bio TEXT,
	avatar TEXT NOT NULL,
	created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS friends (
	id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	user_1 UUID NOT NULL REFERENCES users(id),
	user_2 UUID NOT NULL REFERENCES users(id),
	created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (user_1 <> user_2),
    CHECK (user_1 < user_2),
    UNIQUE (user_1, user_2)
);

CREATE TABLE IF NOT EXISTS friend_requests (
	id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	sender_id UUID NOT NULL REFERENCES users(id),
	receiver_id UUID NOT NULL REFERENCES users(id),
	created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (sender_id <> receiver_id),
    UNIQUE(sender_id, receiver_id)
);

CREATE TABLE IF NOT EXISTS blocks (
	id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	blocker_id UUID NOT NULL REFERENCES users(id),
	blocked_id UUID NOT NULL REFERENCES users(id),
	created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (blocker_id <> blocked_id),
    UNIQUE(blocker_id, blocked_id)
);

CREATE TABLE IF NOT EXISTS chats (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    chat_type chat_type NOT NULL,
    chat_name VARCHAR(50),
    chat_avatar TEXT,
    chat_description TEXT,
    latest_message_id UUID,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS chat_members (
	chat_id UUID NOT NULL REFERENCES chats(id) ON DELETE CASCADE,
	user_id UUID NOT NULL REFERENCES users(id),
	member_role member_role NOT NULL,
	joined_at TIMESTAMPTZ NOT NULL DEFAULT now(),
	PRIMARY KEY(chat_id, user_id)
);

CREATE TABLE IF NOT EXISTS messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    chat_id UUID NOT NULL REFERENCES chats(id) ON DELETE CASCADE,
    sender_id UUID NOT NULL REFERENCES users(id),
	reply_to_message_id UUID REFERENCES messages(id) ON DELETE SET NULL,
    ciphertext TEXT NOT NULL,
    crypto_version INTEGER NOT NULL DEFAULT 1,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS read_receipts (
	message_id UUID NOT NULL REFERENCES messages(id) ON DELETE CASCADE,
	user_id UUID NOT NULL REFERENCES users(id),
	read_at TIMESTAMPTZ NOT NULL DEFAULT now(),
	PRIMARY KEY(message_id, user_id)
);

ALTER TABLE chats
ADD CONSTRAINT fk_chats_latest_message
FOREIGN KEY (latest_message_id)
REFERENCES messages(id)
ON DELETE SET NULL;

CREATE INDEX idx_messages_chat_created
ON messages(chat_id, created_at DESC);
CREATE INDEX idx_messages_sender
ON messages(sender_id);
CREATE INDEX idx_chat_members_user
ON chat_members(user_id);
CREATE INDEX idx_friend_requests_receiver
ON friend_requests(receiver_id);
CREATE INDEX idx_friend_requests_sender
ON friend_requests(sender_id);
CREATE INDEX idx_blocks_blocker
ON blocks(blocker_id);
CREATE INDEX idx_read_receipts_user
ON read_receipts(user_id);