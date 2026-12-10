class Archive
  class Topic
    def self.[](id)
      @cache ||= {}
      @cache[id.to_s] ||= Set.new
    end

    def self.[]=(id, topic)
      @cache ||= {}
      @cache[id.to_s] ||= Set.new
      @cache[id.to_s] << topic
    end

    def initialize(filepath)
      @filepath = filepath
      @id = filepath.basename.to_s.to_i
      @htmls = nil

      @json = nil
      @title = nil
      @posts = nil

      self.class[id] = self
    end
    attr_reader :filepath, :id

    def instance_variables_to_inspect = %i[ @filepath @id ]
    def json = @json ||= filepath.read.parse_as_json
    def title = @title ||= json.fetch(:title)
    def path = @path ||= json.fetch(:path)

    PostAbbrev = Data.define(:by, :at) unless const_defined? :PostAbbrev
    def started = @started ||= posts.first&.then { PostAbbrev.new(by: _1.user.name, at: _1.date) }
    def last_post = @last_post ||= posts.last&.then { PostAbbrev.new(by: _1.user.name, at: _1.date) }
    def htmls
      @htmls ||= filepath.dirname.glob("#{id}*.html")
    end
    def posts
      @posts ||= json.fetch(:posts).map { Post.new _1 }
    end

    def to_html
      breadcrumb_sep = <<~HTML
        <span class="b-icon separator">&gt;</span>
      HTML
      <<~HTML
      <div class="archive-topic" data-topic-id="#{id}">
        <nav class="breadcrumbs-wrapper">
          <ul id="breadcrumbs" class="h-clearfix" itemprop="breadcrumb" itemscope="" itemtype="https://schema.org/BreadcrumbList">
            #{path.map do
              %Q!<li class="crumb">#{_1}</li>! # TODO link it up
            end.join($/)}
            <li class="crumb">#{title}</li>
          </ol>
        </nav>
        <h1 class="main-title js-main-title hide-on-editmode">#{title}</h1>
        <ol>
          #{posts.map.with_index { _1.to_html(_2 + 1) }.join($/)}
        </ol>
      </div>
      HTML
    end

    def materialization_path = filepath.relative_path_from(Archive.root).dirname
    def materialization_target = HtmlMaterializer.root.join(materialization_path, "#{id}.html")
    def materialize!(target: materialization_target, update_if: :missing, &block)
      return unless HtmlMaterializer.should_update? target, update_if
      HtmlMaterializer.new(
        title:,
        content: to_html
      ).call(target, &block)
    end

    def upsert(db: DB)
      Log.info "Upserting topic #{path.join('/')}##{id}"
      db.execute(<<~SQL, [id, path.join('/'), title])
        INSERT INTO
          topics (id, path, title)
          VALUES (?, ?, ?)
        ON CONFLICT (path, id) DO UPDATE SET
          title = excluded.title
      SQL
    end

    def upsert_posts(db: DB)
      percent = " [#{UpsertProgress.current}]" if defined?(UpsertProgress)
      Log.info "Bulk upserting topic #{path.join('/')}##{id} posts#{percent}"
      db.connection.transaction do
        posts.each_slice(500) do |batch|
          parameters = batch.map do
            [ _1.id,
              _1.date,
              _1.title,
              _1.content,
              _1.signature,
              _1.edited.to_json,
              _1.attachments.to_json,
              _1.reactions.to_json,
              _1.user.id,
              _1.thanked_by.to_json
            ]
          end
          placeholders = Array.new(parameters.first.size, '?')
            .join(', ')
            .then { "(#{_1})" }
            .then { Array.new(batch.size, _1).join(', ') }

          sql = <<~SQL
            INSERT INTO
              posts (
                id, date, title, content, signature, edited, attachments,
                reactions, user_id, thanked_by
              ) VALUES #{placeholders}
            ON CONFLICT (id) DO UPDATE SET
              date        = excluded.date,
              title       = excluded.title,
              content     = excluded.content,
              signature   = excluded.signature,
              edited      = excluded.edited,
              attachments = excluded.attachments,
              reactions   = excluded.reactions,
              user_id     = excluded.user_id,
              thanked_by  = excluded.thanked_by  
          SQL

          db.execute(sql, parameters.flatten)
        end
      end
    end
  end
end
