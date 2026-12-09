require 'gum'
module Log
  def self.info(msg) = Gum.log(msg, level: :info, time: :rfc822)
end
