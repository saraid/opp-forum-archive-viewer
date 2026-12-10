require 'debug'

require_relative 'extensions/integer'
require_relative 'extensions/pathname'
require_relative 'extensions/string'

require_relative 'archive/html_materializer'
require_relative 'archive/forum'
require_relative 'archive/topic'
require_relative 'archive/post'
require_relative 'archive/user'

require_relative 'db'
require_relative 'logger'

class Archive
  def self.define_from(pathname) = @instance = new(pathname)
  def self.instance = @instance
  def self.root = instance.root

  def initialize(filepath)
    Log.info "Loading top-level archive into memory."
    @json = filepath.read.parse_as_json
    @root = filepath.dirname

    @categories = @json.fetch(:categories)
    @forums = root.children
      .select(&:directory?)
      .reject { _1.basename.to_s == 'css' }
      .map { Forum.new _1, depth: 0 }

    assign_descriptions_to_subforums!
    Log.info "Done loading top-level archive into memory."
  end
  attr_reader :root, :json
  attr_reader :forums

  def instance_variables_to_inspect = %i[ @root ]

  def puts_summary = forums.each(&:puts_summary)

  HARDCODED_DESCRIPTIONS = {
    'Onyx20' => 'Discussion on the d20-based system used for Onyx Path games',
    'Storypath System' => %[Discussion on the d10-based system used for Onyx Path's games.],
    'Play by Post' => 'For playing roleplaying games on the forums.',
    'The World Below' => %[Adventures in an underground civilization far from the world's surface. The first part of the Earthbane Cycle.],
    %[...The Cyclops's Cave!] => %[Stop-motion monstrosities in the ancient world],
    %[...Beneath the Sea!] => %[1950s sci-fi horror from under the waves],
    %[...[CLASSIFIED]!] => %[1960s mod spy action!],
    %[...Beyond the Grave!] => %[1970s gothic horror],
  }

  private def assign_descriptions_to_subforums!
    # FIXME Pretty sure no forum has the same name. :crossed-fingers:
    descriptions = @categories
      .flat_map { _1.fetch(:forums) }
      .map { [_1.fetch(:title), _1.fetch(:description)] }
      .to_h
    walk_subforums = lambda do |forum|
      forum.subforums.each do |subforum|
        subforum.name
          .then { descriptions.fetch(_1, nil) }
          &.then { subforum.description = _1 }
      end
    end
    forums.each(&walk_subforums)
  end

  def render_category(category)
    metadata, structure = category
    #Log.info "Rendering category #{metadata.fetch(:name)}"
    forum = forums.find { _1.name == metadata.fetch(:name) }
    forums_h = structure.fetch(:forums).select { _1.fetch(:childboards).empty? }
    <<~HTML
    <tr class="category-header">
      <td colspan="4">
        <div class="category-header-cell-wrapper">
          <a class="category" href="./#{forum.materialization_path}/index.html">#{metadata.fetch(:name)}</a>
        </div>
      </td>
    </tr>
    #{forums_h.map { render_forum _1, forum }.join($/)}
    HTML
  end

  def render_forum(metadata, category)
    forum = category.subforums.find { _1.name == metadata.fetch(:title) }
    #Log.info "Rendering forum #{metadata.fetch(:title)}"

    <<~HTML
    <tr class="forum-item main new js-category-subitem">
			<td class="cell-forum">
				<div class="forum-wrapper">
          <div class="forum-info">
            <span class="icon b-icon b-icon__speech-double-large--blue h-left" title="Contains unread posts."></span>
            <a href="./#{forum.materialization_path}/index.html" class="forum-title">#{forum.name}</a>
            <div class="forum-desc">#{metadata.fetch(:description)}</div>
          </div>
				</div>

				<div class="rx-forum-stats h-hide">
          Topics: #{forum.topic_count.grouped}
          Posts: #{forum.post_count.grouped}
				</div>
        <div class="rx-lastpost-info h-hide">
          Last Post:
          <a href="https://forum.theonyxpath.com/forum/onyx-path-announcements/1565521-boundaries-and-in-between-places-monday-meeting-notes#post1565521" class="lastpost-title">Boundaries and In-Between Places [Monday Meeting Notes]</a>
        </div>
			</td>
      <td class="topics-count">#{forum.topic_count.grouped}</td>
      <td class="posts-count">#{forum.post_count.grouped}</td>
			<td class="lastpost">
				<div class="lastpost-wrapper">
          <a class="avatar  h-margin-right-xs h-left">
            <img src="data:image/svg+xml;base64,CgkJCTxzdmcgeG1sbnM9J2h0dHA6Ly93d3cudzMub3JnLzIwMDAvc3ZnJyB2aWV3Qm94PScwIDAgNTAgNTAnPgoJCQkJPHJlY3Qgd2lkdGg9JzEwMCUnIGhlaWdodD0nMTAwJScgZmlsbD0nI2EzNzk1ZCcgLz4KCQkJCTx0ZXh0IHg9JzUwJScgeT0nNTAlJyBmaWxsPSd3aGl0ZScgZm9udC13ZWlnaHQ9J2JvbGQnIGZvbnQtZmFtaWx5PSdBcmlhbCcgZm9udC1zaXplPSczMDAlJyBkb21pbmFudC1iYXNlbGluZT0nY2VudHJhbCcgdGV4dC1hbmNob3I9J21pZGRsZSc+RjwvdGV4dD4KCQkJPC9zdmc+CgkJ" alt="Forum Administrator" title="Forum Administrator" width="32" height="32">
          </a>
          <div class="lastpost-info">
            <div class="lastpost-title-wrapper ellipsis js-ellipsis-has-title" title="Boundaries and In-Between Places [Monday Meeting Notes]">
              <a href="https://forum.theonyxpath.com/forum/onyx-path-announcements/1565521-boundaries-and-in-between-places-monday-meeting-notes#post1565521" class="lastpost-title">Boundaries and In-Between Places [Monday Meeting Notes]</a>
            </div>
            <div class="lastpost-by">
                by <a href="https://forum.theonyxpath.com/member/1-forum-administrator" data-vbnamecard="1">Forum Administrator</a>
            </div>
            <div class="lastpost-date post-date">Yesterday, 05:10 PM</div>
					</div>
				</div>
			</td>
    </tr>
    #{render_subforums forum.subforums}
    HTML
  end

  def render_subforums(subforums)
    return if subforums.empty?
    #Log.info "Rendering #{subforums.size} subforums"

    html = subforums.each_slice(3).map do |row|
      row_html = row.map do |subforum|
        <<~HTML
          <td class="subforum-item">
            <div class="subforum-info">
              <a href="./#{subforum.materialization_path}/index.html" class="subforum-title">#{subforum.name}</a>
              <span class="counts">(#{subforum.topic_count.grouped}/#{subforum.post_count.grouped})</span>
            </div>
          </td>
        HTML
      end.join($/)
      "<tr>#{row_html}</tr>"
    end.join($/)

    <<~HTML
    <tr class="subforum-list js-category-subitem" data-category-collapse-id="23">
      <td colspan="4">
      <div class="subforum-header h-clear">Sub-Forums:</div>
      <table>
        <tbody>
        #{html}
        </tbody>
      </table>
      </td>
    </tr>
    HTML
  end

  def to_html
    <<~HTML
    <div class="b-module canvas-widget subchannel-widget widget-no-border widget-no-header">
      <div class="widget-context">
        <table class="forum-list-container stretch">
        <tr class="forum-list-header">
          <th class="header-forum"><span>Forums</span></th>
          <th class="header-topics"><span>Topics</span></th>
          <th class="header-posts"><span>Posts</span></th>
          <th class="header-lastpost"><span>Last Post</span></th>
        </tr>
        #{@categories.each_slice(2).map { render_category _1 }.join($/)}
        </table>
      </div>
    </div>
    HTML
  end

  def materialization_target = HtmlMaterializer.root.join('index.html')
  def materialize!(target: materialization_target, update_if: :missing, &block)
    return unless HtmlMaterializer.should_update? target, update_if
    start = Time.now

    HtmlMaterializer.new(
      title: 'Onyx Path Publishing Forum Archive',
      content: to_html
    ).call(target, &block)

    { timings: { total_seconds: Time.now - start } }
  end
end
