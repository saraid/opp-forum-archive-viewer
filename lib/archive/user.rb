class Archive
  class User
    def initialize(hash)
      @link, @name, @avatar, @title, @rank, @rank_name, @custom =
        hash.values_at(:link, :name, :avatar, :title, :rank, :'rank-name', :custom)
      @id = link.match(%r[/(?<id>\d+)-.+$])&.values_at(:id)&.first&.to_i
    end
    attr_reader :link, :name, :avatar, :title, :rank, :rank_name, :custom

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
  end
end
