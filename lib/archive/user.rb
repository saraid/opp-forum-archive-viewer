class Archive
  class User
    def initialize(hash)
      @link, @name, @avatar, @title, @rank, @rank_name, @custom =
        hash.values_at(:link, :name, :avatar, :title, :rank, :'rank-name', :custom)
      @id = link.match(%r[/(?<id>\d+)-.+$])&.values_at(:id)&.first&.to_i
    end
    attr_reader :link, :name, :avatar, :title, :rank, :rank_name, :custom
    attr_reader :id

    def instance_variables_to_inspect = %i[ @id @name @title ]

    def to_html
      # <img src="#{avatar}" alt="#{name}" /> # FIXME bother with avatars?

      avatar_img = <<~HTML if avatar.start_with? 'data:'
        <a class="avatar large b-avatar b-avatar--l b-avatar--thread ">
          <img src="#{avatar}" width="200" height="200" alt=#{name}>
        </a>
      HTML

      <<~HTML
      <div class="b-post__userinfo-wrapper h-hide--on-preview">
        <div class="b-userinfo__details">
          <div class="userinfo b-userinfo b-post__hide-when-deleted">
            #{avatar_img}
            <div class="author h-text-size--14" itemprop="author" itemscope="" itemtype="https://schema.org/Person">
              <strong>
                <span itemprop="name">#{name}</span>
              </strong>
            </div>
            <div class="usertitle">#{title}</div>
          </div>
        </div>
      </div>
      HTML
    end

    # Take the first instance of the user and assume the rest are the same,
    # because the scrape naturally should hit a snapshot where a given user state
    # does not vary. Yay assuuuuume.
    #
    # Leaving the other version in because it's probably better when there's
    # an archive update.
    def upsert(db: DB)
      @@_db ||= Set.new
      return if @@_db.include? id # speed things up by not accessing the db
      Log.info "Upserting user #{name} #{id}"
      params = [id, link, name, avatar, title, rank, rank_name, custom.to_json]
      db.execute(<<~SQL, params)
        INSERT INTO
          users (id, link, name, avatar, title, rank, rank_name, custom)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT (id) DO NOTHING
      SQL
      @@_db << id
     #db.execute(<<~SQL, params)
     #  INSERT INTO
     #    users (id, link, name, avatar, title, rank, rank_name, custom)
     #    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
     #  ON CONFLICT (id) DO UPDATE SET
     #    link      = excluded.link,
     #    name      = excluded.name,
     #    avatar    = excluded.avatar,
     #    title     = excluded.title,
     #    rank      = excluded.rank,
     #    rank_name = excluded.rank_name,
     #    custom    = excluded.custom
     #SQL
    end
  end
end
