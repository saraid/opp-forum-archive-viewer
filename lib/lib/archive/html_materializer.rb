require 'tempfile'

class Archive
  class HtmlMaterializer
    def self.root 
      @root ||= [
        ENV['MATERIALIZATION_FOLDER']&.then { Pathname.new _1 },
        #Pathname.new(__dir__).join('..', '..', 'out'),
      ].compact.first.tap(&:mkpath).realpath
    end
    def self.set_root!(path) = @root = path

    def self.repo_root = Pathname.new(__dir__).join('..', '..').cleanpath
    def self.metadata
      @metadata ||= {
        styles: [
          repo_root.join('styles.css'),
          *Archive.root.join('css')
            .children.select { _1.extname == '.css' }
        ].map { %Q!<style type="text/css">#{_1.read}</style>! }.join($/),
        scripts: [
          repo_root.join('script.js'),
        ].map { %Q!<script type="text/javascript">#{_1.read}</script>! }.join($/),
      }
    end

    def self.should_update?(target, condition)
      case condition
      when :missing then !target.exist?
      # when :stale then target.mtime < not sure how to define this.
      when :always then true
      end
    end

    def initialize(title:, content:)
      @title, @content = title, content
    end

    def instance_variables_to_inspect = []

    private def data
      @data ||= <<~HTML
        <!DOCTYPE html>
        <html>
          <head>
            <title>#{@title}</title>
            <meta charset="utf-8" />
            #{self.class.metadata.fetch(:styles)}
            #{self.class.metadata.fetch(:scripts)}
          </head>
          <body>
            <main id="content">
              <div id="canvas-layout-container">
                #{@content}
              </div>
              <div class="h-clear"></div>
            </main>
            <footer id="footer">
              <nav id="footer-tabbar" class="h-clearfix js-shrink-event-parent">
                <ul class="h-left js-footer-chooser-list h-margin-left-xxl js-shrink-event-child">
                  <li class="js-shrink-event-child">
                    Generated at #{Time.now}.
                  </li>
                </ul>
                <ul class="nav-list h-right js-footer-nav-list h-margin-right-xxl b-comp-menu-horizontal js-comp-menu-horizontal js-comp-menu--dropdown-on-xsmall b-comp-menu-dropdown--inactive js-shrink-event-child js-shrink-event-parent">
                  <li class="js-shrink-event-child">
                    <a href="#" class="js-footer-go-to-top">Go to top</a>
                  </li>
                </ul>
              </nav>
            </footer>
          </body>
        </html>
        <!-- Materialized at #{Time.now} -->
      HTML
    end

    private def writer(&block)
      lambda do |f|
        f.puts data
        f.flush
        block&.call(f)
      end
    end

    def call(target, &block)
      case target
      when Pathname
        target.dirname.mkpath
        target.open('w', &writer(&block))
        Log.info "Wrote to #{target}"
      when nil
        Tempfile.open(['', '.html'], &writer(&block))
        Log.info "Wrote to tempfile."
      else
        raise ArgumentError, "what is #{target.inspect}"
      end
    end
  end
end
