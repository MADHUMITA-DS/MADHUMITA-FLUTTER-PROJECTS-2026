-- Volunteer Finder — database schema + seed records
-- Target dialect: MySQL 8 / MariaDB 10.5+
-- Mirrors the data model used by the Flutter app (lib/models, lib/services).
-- Demo login passwords: vol@demo.com / demo1234, user@demo.com / demo1234

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS notifications;
DROP TABLE IF EXISTS messages;
DROP TABLE IF EXISTS chats;
DROP TABLE IF EXISTS session_requests;
DROP TABLE IF EXISTS volunteer_availability;
DROP TABLE IF EXISTS volunteer_languages;
DROP TABLE IF EXISTS volunteer_skills;
DROP TABLE IF EXISTS volunteer_profiles;
DROP TABLE IF EXISTS user_credentials;
DROP TABLE IF EXISTS users;

SET FOREIGN_KEY_CHECKS = 1;

-- ---------------------------------------------------------------------------
-- users
-- ---------------------------------------------------------------------------
CREATE TABLE users (
  uid         VARCHAR(36)  NOT NULL,
  name        VARCHAR(120) NOT NULL,
  email       VARCHAR(190) NOT NULL,
  phone       VARCHAR(30)  NOT NULL,
  location    VARCHAR(190) NOT NULL,
  role        ENUM('volunteer','requester') NOT NULL DEFAULT 'requester',
  avatar      VARCHAR(16)  DEFAULT NULL,
  created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (uid),
  UNIQUE KEY uq_users_email (email),
  KEY idx_users_role (role)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- user_credentials  (mirrors AuthService password store; provided by Firebase Auth in production)
-- ---------------------------------------------------------------------------
CREATE TABLE user_credentials (
  uid            VARCHAR(36)  NOT NULL,
  email          VARCHAR(190) NOT NULL,
  password_hash  VARCHAR(255) NOT NULL,
  created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (uid),
  UNIQUE KEY uq_credentials_email (email),
  CONSTRAINT fk_credentials_user
    FOREIGN KEY (uid) REFERENCES users (uid) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- volunteer_profiles
-- ---------------------------------------------------------------------------
CREATE TABLE volunteer_profiles (
  volunteer_id  VARCHAR(36)  NOT NULL,
  name          VARCHAR(120) NOT NULL,
  email         VARCHAR(190) NOT NULL,
  phone         VARCHAR(30)  DEFAULT NULL,
  location      VARCHAR(190) DEFAULT NULL,
  avatar        VARCHAR(16)  DEFAULT NULL,
  experience    TEXT         DEFAULT NULL,
  about         TEXT         DEFAULT NULL,
  created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (volunteer_id),
  KEY idx_vp_location (location),
  CONSTRAINT fk_vp_user
    FOREIGN KEY (volunteer_id) REFERENCES users (uid) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- volunteer_skills
-- ---------------------------------------------------------------------------
CREATE TABLE volunteer_skills (
  volunteer_id  VARCHAR(36) NOT NULL,
  skill         VARCHAR(80) NOT NULL,
  PRIMARY KEY (volunteer_id, skill),
  KEY idx_skills_skill (skill),
  CONSTRAINT fk_skills_volunteer
    FOREIGN KEY (volunteer_id) REFERENCES volunteer_profiles (volunteer_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- volunteer_languages
-- ---------------------------------------------------------------------------
CREATE TABLE volunteer_languages (
  volunteer_id  VARCHAR(36) NOT NULL,
  language      VARCHAR(80) NOT NULL,
  PRIMARY KEY (volunteer_id, language),
  CONSTRAINT fk_languages_volunteer
    FOREIGN KEY (volunteer_id) REFERENCES volunteer_profiles (volunteer_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- volunteer_availability
-- ---------------------------------------------------------------------------
CREATE TABLE volunteer_availability (
  id            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  volunteer_id  VARCHAR(36)  NOT NULL,
  day_of_week   ENUM('Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday') NOT NULL,
  start_time    TIME         NOT NULL,
  end_time      TIME         NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_availability (volunteer_id, day_of_week, start_time, end_time),
  KEY idx_availability_volunteer (volunteer_id),
  CONSTRAINT fk_availability_volunteer
    FOREIGN KEY (volunteer_id) REFERENCES volunteer_profiles (volunteer_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- session_requests
-- ---------------------------------------------------------------------------
CREATE TABLE session_requests (
  request_id      VARCHAR(36)  NOT NULL,
  requester_id    VARCHAR(36)  NOT NULL,
  volunteer_id    VARCHAR(36)  NOT NULL,
  requester_name  VARCHAR(120) NOT NULL,
  volunteer_name  VARCHAR(120) NOT NULL,
  purpose         VARCHAR(255) NOT NULL,
  required_skill  VARCHAR(120) NOT NULL,
  session_date    DATE         NOT NULL,
  start_time      TIME         NOT NULL,
  end_time        TIME         NOT NULL,
  location        VARCHAR(190) NOT NULL,
  message         TEXT         NOT NULL,
  status          ENUM('pending','accepted','rejected','completed','cancelled') NOT NULL DEFAULT 'pending',
  created_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (request_id),
  KEY idx_requests_requester (requester_id),
  KEY idx_requests_volunteer (volunteer_id),
  KEY idx_requests_status (status),
  CONSTRAINT fk_requests_requester
    FOREIGN KEY (requester_id) REFERENCES users (uid) ON DELETE CASCADE,
  CONSTRAINT fk_requests_volunteer
    FOREIGN KEY (volunteer_id) REFERENCES users (uid) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- chats
-- ---------------------------------------------------------------------------
CREATE TABLE chats (
  chat_id          VARCHAR(80)  NOT NULL,
  requester_id     VARCHAR(36)  NOT NULL,
  volunteer_id     VARCHAR(36)  NOT NULL,
  request_id       VARCHAR(36)  NOT NULL,
  created_at       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  last_message     TEXT         DEFAULT NULL,
  last_message_at  DATETIME     DEFAULT NULL,
  PRIMARY KEY (chat_id),
  UNIQUE KEY uq_chats_request (request_id),
  KEY idx_chats_requester (requester_id),
  KEY idx_chats_volunteer (volunteer_id),
  CONSTRAINT fk_chats_requester
    FOREIGN KEY (requester_id) REFERENCES users (uid) ON DELETE CASCADE,
  CONSTRAINT fk_chats_volunteer
    FOREIGN KEY (volunteer_id) REFERENCES users (uid) ON DELETE CASCADE,
  CONSTRAINT fk_chats_request
    FOREIGN KEY (request_id) REFERENCES session_requests (request_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- messages
-- ---------------------------------------------------------------------------
CREATE TABLE messages (
  message_id   VARCHAR(36) NOT NULL,
  chat_id      VARCHAR(80) NOT NULL,
  sender_id    VARCHAR(36) NOT NULL,
  receiver_id  VARCHAR(36) NOT NULL,
  message      TEXT        NOT NULL,
  timestamp    DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (message_id),
  KEY idx_messages_chat (chat_id, timestamp),
  KEY idx_messages_sender (sender_id),
  CONSTRAINT fk_messages_chat
    FOREIGN KEY (chat_id) REFERENCES chats (chat_id) ON DELETE CASCADE,
  CONSTRAINT fk_messages_sender
    FOREIGN KEY (sender_id) REFERENCES users (uid) ON DELETE CASCADE,
  CONSTRAINT fk_messages_receiver
    FOREIGN KEY (receiver_id) REFERENCES users (uid) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- notifications
-- ---------------------------------------------------------------------------
CREATE TABLE notifications (
  id          VARCHAR(36)  NOT NULL,
  user_id     VARCHAR(36)  NOT NULL,
  title       VARCHAR(190) NOT NULL,
  body        TEXT         NOT NULL,
  type        ENUM('request','status','chat','system') NOT NULL DEFAULT 'system',
  is_read     TINYINT(1)   NOT NULL DEFAULT 0,
  created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_notifications_user (user_id, is_read, created_at),
  CONSTRAINT fk_notifications_user
    FOREIGN KEY (user_id) REFERENCES users (uid) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ===========================================================================
-- RECORDS
-- ===========================================================================

INSERT INTO users (uid, name, email, phone, location, role, avatar, created_at, updated_at) VALUES
  ('vol-demo', 'Sarah Johnson',  'vol@demo.com',       '+1 555 0101', 'New York, NY',     'volunteer', '👩', '2026-01-12 09:00:00', '2026-09-16 09:00:00'),
  ('req-demo', 'Alex Martin',    'user@demo.com',      '+1 555 0202', 'New York, NY',     'requester', '🧑', '2026-02-04 10:30:00', '2026-09-16 10:30:00'),
  ('vol-2',    'Daniel Lee',     'daniel@example.com', '+1 555 0303', 'Brooklyn, NY',     'volunteer', '👨', '2026-03-08 11:00:00', '2026-09-15 11:00:00'),
  ('vol-3',    'Priya Sharma',   'priya@example.com',  '+1 555 0404', 'Jersey City, NJ',  'volunteer', '👩', '2026-04-21 14:00:00', '2026-09-14 14:00:00'),
  ('vol-4',    'Michael Chen',   'michael@example.com','+1 555 0505', 'Queens, NY',       'volunteer', '🧔', '2026-05-30 08:15:00', '2026-09-13 08:15:00');

INSERT INTO user_credentials (uid, email, password_hash, created_at, updated_at) VALUES
  ('vol-demo', 'vol@demo.com',       '$2b$12$demo.hash.volunteer.not.a.real.hash', '2026-01-12 09:00:00', '2026-01-12 09:00:00'),
  ('req-demo', 'user@demo.com',      '$2b$12$demo.hash.requester.not.a.real.hash', '2026-02-04 10:30:00', '2026-02-04 10:30:00'),
  ('vol-2',    'daniel@example.com', '$2b$12$demo.hash.daniel.not.a.real.hash',    '2026-03-08 11:00:00', '2026-03-08 11:00:00'),
  ('vol-3',    'priya@example.com',  '$2b$12$demo.hash.priya.not.a.real.hash',     '2026-04-21 14:00:00', '2026-04-21 14:00:00'),
  ('vol-4',    'michael@example.com','$2b$12$demo.hash.michael.not.a.real.hash',   '2026-05-30 08:15:00', '2026-05-30 08:15:00');

INSERT INTO volunteer_profiles
  (volunteer_id, name, email, phone, location, avatar, experience, about, created_at, updated_at) VALUES
  ('vol-demo', 'Sarah Johnson', 'vol@demo.com', '+1 555 0101', 'New York, NY', '👩',
   '3 years of teaching computer basics to school children.',
   'I love helping people learn new digital skills. Patient, friendly and flexible with timings.',
   '2026-01-12 09:00:00', '2026-09-16 09:00:00'),
  ('vol-2', 'Daniel Lee', 'daniel@example.com', '+1 555 0303', 'Brooklyn, NY', '👨',
   '5 years as a certified first responder and caregiver.',
   'I support elderly neighbours with medical visits and daily errands whenever possible.',
   '2026-03-08 11:00:00', '2026-09-15 11:00:00'),
  ('vol-3', 'Priya Sharma', 'priya@example.com', '+1 555 0404', 'Jersey City, NJ', '👩',
   '2 years of tutoring and children''s activity volunteering.',
   'Creative teacher who makes learning fun. Available for after-school programs and workshops.',
   '2026-04-21 14:00:00', '2026-09-14 14:00:00'),
  ('vol-4', 'Michael Chen', 'michael@example.com', '+1 555 0505', 'Queens, NY', '🧔',
   '4 years organizing food drives and community events.',
   'Passionate about food security. Coordinate weekly distribution drives across the city.',
   '2026-05-30 08:15:00', '2026-09-13 08:15:00');

INSERT INTO volunteer_skills (volunteer_id, skill) VALUES
  ('vol-demo', 'Teaching'),
  ('vol-demo', 'Computer Skills'),
  ('vol-demo', 'Community Service'),
  ('vol-2', 'Medical Assistance'),
  ('vol-2', 'Elderly Care'),
  ('vol-2', 'Transportation'),
  ('vol-3', 'Teaching'),
  ('vol-3', 'Child Care'),
  ('vol-3', 'Event Support'),
  ('vol-4', 'Food Distribution'),
  ('vol-4', 'Community Service'),
  ('vol-4', 'Event Support');

INSERT INTO volunteer_languages (volunteer_id, language) VALUES
  ('vol-demo', 'English'),
  ('vol-demo', 'Hindi'),
  ('vol-2', 'English'),
  ('vol-2', 'Korean'),
  ('vol-3', 'English'),
  ('vol-3', 'Hindi'),
  ('vol-3', 'Telugu'),
  ('vol-4', 'English'),
  ('vol-4', 'Mandarin');

INSERT INTO volunteer_availability (volunteer_id, day_of_week, start_time, end_time) VALUES
  ('vol-demo', 'Monday',    '10:00:00', '13:00:00'),
  ('vol-demo', 'Wednesday', '14:00:00', '18:00:00'),
  ('vol-demo', 'Saturday',  '09:00:00', '17:00:00'),
  ('vol-2',    'Tuesday',   '09:00:00', '12:00:00'),
  ('vol-2',    'Thursday',  '09:00:00', '15:00:00'),
  ('vol-2',    'Sunday',    '08:00:00', '11:00:00'),
  ('vol-3',    'Monday',    '15:00:00', '19:00:00'),
  ('vol-3',    'Wednesday', '15:00:00', '19:00:00'),
  ('vol-3',    'Friday',    '15:00:00', '19:00:00'),
  ('vol-4',    'Saturday',  '08:00:00', '14:00:00'),
  ('vol-4',    'Sunday',    '09:00:00', '13:00:00');

INSERT INTO session_requests
  (request_id, requester_id, volunteer_id, requester_name, volunteer_name, purpose,
   required_skill, session_date, start_time, end_time, location, message, status,
   created_at, updated_at) VALUES
  ('req-demo-2', 'req-demo', 'vol-2', 'Alex Martin', 'Daniel Lee',
   'Elderly care assistance', 'Elderly Care', '2026-09-20', '10:00:00', '12:00:00',
   'Brooklyn, NY',
   'Hi Daniel,\n\nI would like to request your help for an Elderly care assistance session on 20 Sep 2026 from 10:00 AM to 12:00 PM at Brooklyn, NY.\n\nI would appreciate your support for this session.\n\nPlease let me know if you are available.\n\nThank you.',
   'accepted', '2026-09-14 09:15:00', '2026-09-15 09:15:00');

INSERT INTO chats
  (chat_id, requester_id, volunteer_id, request_id, created_at, last_message, last_message_at) VALUES
  ('11111111-2222-4333-8444-555555555501', 'req-demo', 'vol-2', 'req-demo-2',
   '2026-09-15 09:15:00', 'Happy to help! See you on the day, Alex.', '2026-09-15 14:40:00');

INSERT INTO messages (message_id, chat_id, sender_id, receiver_id, message, timestamp) VALUES
  ('11111111-2222-4333-8444-5555555555a1', '11111111-2222-4333-8444-555555555501',
   'req-demo', 'vol-2', 'Hi Daniel! Thanks for accepting my request.', '2026-09-15 14:20:00'),
  ('11111111-2222-4333-8444-5555555555b2', '11111111-2222-4333-8444-555555555501',
   'vol-2', 'req-demo', 'Happy to help! See you on the day, Alex.', '2026-09-15 14:40:00');

INSERT INTO notifications (id, user_id, title, body, type, is_read, created_at) VALUES
  ('22222222-3333-4444-8555-666666666601', 'vol-2', 'New session request',
   'Alex Martin requested a Elderly Care session on 20 Sep 2026.', 'request', 1, '2026-09-14 09:15:00'),
  ('22222222-3333-4444-8555-666666666602', 'req-demo', 'Session accepted',
   'Daniel Lee accepted your request. Chat is now available.', 'status', 1, '2026-09-15 09:15:00'),
  ('22222222-3333-4444-8555-666666666603', 'vol-2', 'New message',
   'You received a new message from Alex Martin.', 'chat', 0, '2026-09-15 14:20:00');

-- ===========================================================================
-- STATUS / COMPLETION RECORDS
-- ===========================================================================

INSERT INTO session_requests
  (request_id, requester_id, volunteer_id, requester_name, volunteer_name, purpose,
   required_skill, session_date, start_time, end_time, location, message, status,
   created_at, updated_at) VALUES
  ('req-completed-1', 'req-demo', 'vol-3', 'Alex Martin', 'Priya Sharma',
   'After-school reading support', 'Teaching', '2026-08-28', '15:30:00', '17:30:00',
   'Jersey City, NJ',
   'Hi Priya,\n\nI would like to request your help for an After-school reading support session on 28 Aug 2026 from 3:30 PM to 5:30 PM at Jersey City, NJ.\n\nI would appreciate your support for this session.\n\nPlease let me know if you are available.\n\nThank you.',
   'completed', '2026-08-20 12:00:00', '2026-08-28 18:00:00'),
  ('req-pending-1', 'req-demo', 'vol-4', 'Alex Martin', 'Michael Chen',
   'Food drive coordination', 'Food Distribution', '2026-09-26', '09:00:00', '12:00:00',
   'Queens, NY',
   'Hi Michael,\n\nI would like to request your help for a Food drive coordination session on 26 Sep 2026 from 9:00 AM to 12:00 PM at Queens, NY.\n\nI would appreciate your support for this session.\n\nPlease let me know if you are available.\n\nThank you.',
   'pending', '2026-09-16 08:00:00', '2026-09-16 08:00:00');

INSERT INTO notifications (id, user_id, title, body, type, is_read, created_at) VALUES
  ('22222222-3333-4444-8555-666666666604', 'vol-4', 'New session request',
   'Alex Martin requested a Food Distribution session on 26 Sep 2026.', 'request', 0, '2026-09-16 08:00:00');
