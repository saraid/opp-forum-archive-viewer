class Archive
  class Forum
    def initialize(filepath, depth: 0)
      @filepath = filepath
      @depth = depth
      @subforums = filepath.children
        .select(&:directory?)
        .reject { _1.basename.to_s == 'css' }
        .map { Forum.new _1, depth: depth + 1 }
      @raw_topics = filepath.children
        .select(&:file?)
        .select { _1.basename.to_s.match? /^\d+$/ }
        .map { Topic.new _1 }
      @name = nil
      @path = nil

      assign_descriptions_to_subforums!
    end
    attr_reader :filepath
    attr_reader :subforums
    attr_accessor :description

    def instance_variables_to_inspect = %i[ @filepath ]

    def name
      return @name if @name
      recursor = lambda do |forum|
        path = forum.topics.first&.path
        return path[@depth+2] if path
        return filepath.basename.to_s if forum.subforums.empty?
        recursor.call(subforums.first)
      end
      @name = recursor.call(self)
    end

    private def assign_descriptions_to_subforums!
      require 'oga'
      filepath.glob('f-*.html')
      #Oga.parse_html
    end

    def topics
      @topics ||= @raw_topics
        .reject { _1.path.empty? || _1.posts.empty? }
    end

    def topic_count
      return @topic_count if @topic_count
      Log.info "Calculating topic count for #{materialization_path}"
      count = topics.size
      recursor = lambda do |forum|
        count += forum.topic_count
        forum.subforums.each(&recursor)
      end
      subforums.each(&recursor)
      count
    end

    def post_count
      return @post_count if @post_count
      Log.info "Calculating post count for #{materialization_path}"
      count = topics.map(&:posts).map(&:size).sum
      recursor = lambda do |forum|
        count += forum.post_count
        forum.subforums.each(&recursor)
      end
      subforums.each(&recursor)
      count
    end

    def puts_summary
      indent = ' ' * @depth * 2
      puts "#{indent}#{name} (#{topic_count}/#{post_count})"
      subforums.each(&:puts_summary)
    end

    def to_html
      render_subforum = lambda do |subforum|
        url = [
          '.',
          subforum.materialization_path.relative_path_from(materialization_path),
          'index.html'
        ].join('/')
        <<~HTML
          <tr class="forum-item sub js-category-subitem">
            <td class="cell-forum">
              <div class="forum-wrapper">
                <div class="forum-info">
                  <a href="#{url}" class="forum-title">#{subforum.name}</a>
                  <div class="forum-desc">#{subforum.description}</div>
                  </div>
              </div>
            </td>
            <td class="topics-count">#{subforum.topic_count.grouped}</td>
            <td class="posts-count">#{subforum.post_count.grouped}</td>
          </tr>
        HTML
      end

      render_topic = lambda do |topic|
        url = [
          '.',
          topic.materialization_path.relative_path_from(materialization_path),
          "#{topic.id}.html"
        ].join('/')
        <<~HTML
          <tr class="topic-item read js-topic-item">
            <td class="cell-topic-image js-full-height" style="height: 42px;">
              <span class="vb-icon vb-icon-topic-status " title=""></span>
            </td>
            <td class="cell-topic js-cell-topic">
              <div class="topic-wrapper js-topic-wrapper h-wordwrap">
                <a href="#{url}" class="topic-title js-topic-title">#{topic.title}</a>
                <span class="h-hide-on-large h-hide-on-wide-column">
                  by <a>#{topic.started&.by}</a>
                </span>
              </div>
              <div class="topic-info h-clear h-hide-on-small h-hide-on-narrow-column">
                Started by <a>#{topic.started&.by}</a>, <span class="date">#{topic.started&.at}</span>
              </div>
            </td>
            <td class="cell-icons">
            </td>
            <td class="cell-count">
              <div class="posts-count">#{(topic.posts.size - 1).grouped} responses</div>
            </td>
            <td class="cell-lastpost">
              <span class="h-hide-on-large h-hide-on-wide-column">Last Post</span>
              <div class="lastpost-by">
                by <a>#{topic.last_post&.by}</a>
              </div>
              <span class="post-date">#{topic.last_post&.at}</span>
            </td>
          </tr>
        HTML
      end

      html = []

      html << <<~HTML
      <div class="b-module canvas-widget default-widget page-title-widget widget-no-header-buttons widget-no-border">
        <div class="widget-header h-clearfix">
          <div class="module-title h-left">
            <h1 class="main-title js-main-title hide-on-editmode">#{name}</h1>
          </div>
        </div>
      </div>
      HTML

      html << <<~HTML if subforums.any?
        <div class="b-module canvas-widget subchannel-widget widget-no-border widget-no-header">
          <div class="widget-content">
            <table class="forum-list-container stretch">
            <tbody><tr class="forum-list-header">
              <th class="header-forum"><span>Sub-Forums</span></th>
              <th class="header-topics"><span>Topics</span></th>
              <th class="header-posts"><span>Posts</span></th>
            </tr>
            #{subforums.map { render_subforum.call _1 }.join($/)}
            </tbody>
            </table>
          </div>
        </div>
      HTML

      html << <<~HTML if topics.any?
        <div class="b-module canvas-widget subchannel-widget widget-no-border widget-no-header">
          <div class="widget-content">
            <table class="topic-list-container conversation-list">
            <thead class="topic-list-header h-hide-on-xsmall js-subtoolbar-list-header">
              <tr>
                <th class="header-topic-image"></th>
                <th class="header-topic"><span>Topics</span></th>
                <th class="header-icons"></th>
                <th class="header-stats"><span>Statistics</span></th>
                <th class="header-lastpost"><span>Last Post</span></th>
              </tr>
            </thead>
            <tbody class="topic-list h-clear">
              #{topics
                .sort_by { _1.started&.at.to_s }
                .map { render_topic.call _1 }
                .join($/)
              }
            </tbody>
            </table>
          </div>
        </div>
      HTML

      html.join($/)
    end

    def materialization_path 
      @path ||= filepath.relative_path_from Archive.root
    end
    def materialization_target = HtmlMaterializer.root
      .join(materialization_path, 'index.html')
    def materialize!(target: materialization_target, update_if: :missing, &block)
      return unless HtmlMaterializer.should_update? target, update_if
      HtmlMaterializer.new(
        title: name,
        content: to_html
      ).call(target, &block)
    end

    def upsert(db: DB)
      Log.info "Upserting forum #{name}"
      params = [materialization_path.to_s, name, description, topic_count, post_count]
      db.execute(<<~SQL, params)
        INSERT INTO
          forums (path, name, description, topic_count, post_count)
          VALUES (?, ?, ?, ?, ?)
        ON CONFLICT (path, name) DO UPDATE SET
          description = excluded.description,
          topic_count = excluded.topic_count,
          post_count = excluded.post_count
      SQL
    end

    def upsert_topics(db: DB)
      Log.info "Upserting forum topics #{name}"
      forum_id = db.execute(<<~SQL, [materialization_path.to_s, name]).first.first
        SELECT id FROM forums WHERE path = ? AND name = ?
      SQL

      topics.each do
        db.execute(<<~SQL, [forum_id, _1.id])
          INSERT INTO
            forum_topics (forum_id, topic_id)
            VALUES (?, ?)
          ON CONFLICT (forum_id, topic_id) DO NOTHING
        SQL
      end
    end
  end
end
