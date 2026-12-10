class Archive
  class Post
    def initialize(hash)
      @date, @id, @title, @content, @signature, @edited, @attachments, @reactions, user, @thanked_by =
        hash.values_at(:date, :id, :title, :content, :signature, :edited, :attachments, :reactions, :user, :thankedby)
      @user = User.new user
    end
    attr_reader :date, :id, :title, :content, :signature, :edited, :attachments, :reactions, :user, :thanked_by

    def instance_variables_to_inspect = %i[ @id ]

    def to_html(index)
      # <div class="archive-post-signature">#{signature}</div> --> TODO keep?
      post_classes = "b-post js-post js-comment-entry__parent h-restore--on-preview b-post--text b-post--first js-conversation-starter h-left h-clear js-slideshow__gallery-node js-poll__parent"
      local_date = Time.parse(date).strftime('%m-%d-%Y, %I:%M %p') # Kinda meaningless, given the script, but good to have a fallback.

      <<~HTML
      <li data-post-id="#{id}" class="#{post_classes}">
        <a name="post#{id}"></a>
        <div class="b-post__grid-container">
          #{user.to_html}
          <div class="js-post__content-wrapper b-post__body-wrapper h-restore--on-preview">
            <a class="b-post__count js-show-post-link">##{index}</a>
            <div class="b-post__body h-restore--on-preview h-padding-16">
							<h2 class="b-post__title js-post-title b-post__hide-when-deleted" itemprop="headline">#{title}</h2>
							<div class="b-post__timestamp">
                <time itemprop="dateCreated" datetime="#{date}">
                  #{local_date}
                </time>
              </div>
              <div class="OLD__post-content h-padding-vert-xl">
                <div class="js-post__content-text restore h-wordwrap">
                  #{content}
                </div>
              </div>
              <div class="post-signature restore">
                #{signature}
              </div>
            </div>
          </div>
        </div>
      </li>
      HTML
    end

    # Gonna be really funny if multiple posts with the same id are different...
    def upsert(db: DB)
      percent = " [#{UpsertProgress.current}]" if defined?(UpsertProgress)
      Log.info "Upserting post #{id}#{percent}"
      params = [
        id, date, title, content, signature, edited.to_json,
        attachments.to_json, reactions.to_json, user.id, thanked_by.to_json
      ]
      db.execute(<<~SQL, params)
        INSERT INTO
          posts (
            id, date, title, content, signature, edited, attachments,
            reactions, user_id, thanked_by
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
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
    end
  end
end
