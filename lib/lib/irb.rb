#!/usr/bin/env ruby

require_relative './archive'
require 'dotenv'

Dotenv.load

def archive
  @archive ||= [
    ENV['ARCHIVE_JSON']&.then { Pathname.new _1 },
    Pathname.new(__dir__)
      .join('..', '..')
      .join('forum_backup')
      .glob('b-*').first,
  ]
    .compact.first
    .realpath
    .then { Archive.define_from _1 }
end

def open_browser = lambda { |file| system("open #{file.path}") }

def recursively_materialize(target = :everything, with_topics: true, update_if: :missing)
  start = Time.now

  recursor = lambda do |forum|
    forum.materialize!(update_if:)
    forum.topics.each { _1.materialize!(update_if:) } if with_topics
    forum.subforums.each(&recursor)
  end

  case target
  when :everything
    archive.materialize!(update_if:)
    archive.forums.each(&recursor)
  else recursor.call target
  end

  { timings: { total_seconds: Time.now - start }}
end

require 'irb'
IRB.start
