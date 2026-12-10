CREATE TABLE IF NOT EXISTS users (
  id integer primary key,
  link text,
  name text,
  avatar text,
  title text,
  rank text,
  rank_name text,
  custom text
);

CREATE TABLE IF NOT EXISTS posts (
  id integer primary key,
  date text, -- save as iso8601, remember
  title text,
  content text,
  signature text,
  edited text,
  attachments text,
  reactions text,
  user_id integer,
  thanked_by text
);

CREATE TABLE IF NOT EXISTS topics (
  id integer, -- notably not a primary key because some topics are duplicated
  path text,
  title text,
  unique(path, id)
);

CREATE TABLE IF NOT EXISTS forums (
  id integer primary key,
  path text,
  name text,
  description text,
  topic_count integer,
  post_count integer,
  unique(path, name)
);

-- many-to-many because some topics can be in multiple forums
-- probably due to a thread move
-- this can be simplified to 1-1 later
CREATE TABLE IF NOT EXISTS forum_topics (
  forum_id integer,
  topic_id integer,
  unique(forum_id, topic_id)
);
