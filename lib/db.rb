require 'sqlite3'

module DB
  def self.connection = @database ||= File.join(__dir__, '..', 'db', 'sqlite.db')
    .then { SQLite3::Database.new _1 }

  def self.execute(sql, params) = connection.execute(sql, params)
end
