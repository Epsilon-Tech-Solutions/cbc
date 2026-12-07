# frozen_string_literal: true

require 'json'
require 'open3'
require 'fileutils'

module CbcCore
  # Thread-safe SQLite3 CLI wrapper using JSON output mode and strict SQL binding.
  class Database
    attr_reader :db_path

    def initialize(db_path)
      @db_path = db_path
      @mutex = Mutex.new
      FileUtils.mkdir_p(File.dirname(@db_path))
    end

    def sql_quote(value)
      case value
      when nil
        'NULL'
      when Integer, Float
        value.to_s
      when TrueClass
        '1'
      when FalseClass
        '0'
      else
        "'" + value.to_s.delete("\0").gsub("'", "''") + "'"
      end
    end

    # Replaces ? placeholders safely using bound values.
    def bind(sql, params = [])
      return sql if params.nil? || params.empty?

      idx = 0
      sql.gsub('?') do
        raise ArgumentError, "Too few SQL bind parameters for query: #{sql}" if idx >= params.length

        val = sql_quote(params[idx])
        idx += 1
        val
      end
    end

    def query(sql, params = [])
      bound = bind(sql, params)
      full_sql = ".timeout 5000\nPRAGMA foreign_keys = ON;\n#{bound}"
      stdout = @mutex.synchronize do
        out, err, status = Open3.capture3('sqlite3', '-batch', '-json', @db_path, stdin_data: full_sql)
        raise "SQLite Error: #{err.strip} | SQL: #{bound}" unless status.success?

        out
      end
      return [] if stdout.nil? || stdout.strip.empty?

      JSON.parse(stdout)
    end

    def query_one(sql, params = [])
      query(sql, params).first
    end

    def execute(sql, params = [])
      bound = bind(sql, params)
      full_sql = ".timeout 5000\nPRAGMA foreign_keys = ON;\n#{bound}"
      @mutex.synchronize do
        _out, err, status = Open3.capture3('sqlite3', '-batch', @db_path, stdin_data: full_sql)
        raise "SQLite Error: #{err.strip} | SQL: #{bound}" unless status.success?
      end
      true
    end

    # Inserts a row and returns last_insert_rowid() atomically inside one sqlite3 invocation.
    def insert(sql, params = [])
      bound = bind(sql, params).sub(/;\s*\z/, '')
      full_sql = <<~SQL
        .timeout 5000
        PRAGMA foreign_keys = ON;
        BEGIN IMMEDIATE;
        #{bound};
        SELECT last_insert_rowid() AS id;
        COMMIT;
      SQL
      stdout = @mutex.synchronize do
        out, err, status = Open3.capture3('sqlite3', '-batch', '-json', @db_path, stdin_data: full_sql)
        raise "SQLite Insert Error: #{err.strip} | SQL: #{bound}" unless status.success?

        out
      end
      rows = JSON.parse(stdout)
      rows.last['id']
    end

    def execute_script_file(file_path)
      sql = File.read(file_path)
      @mutex.synchronize do
        _out, err, status = Open3.capture3('sqlite3', '-batch', @db_path, stdin_data: sql)
        raise "SQLite Script Error (#{file_path}): #{err.strip}" unless status.success?
      end
      true
    end

    def migrate!(migrations_dir)
      execute('PRAGMA journal_mode = WAL;')
      execute('CREATE TABLE IF NOT EXISTS schema_migrations (version TEXT PRIMARY KEY, applied_at TEXT NOT NULL DEFAULT (datetime(\'now\')));')
      Dir.glob(File.join(migrations_dir, '*.sql')).sort.each do |file|
        version = File.basename(file)
        existing = query_one('SELECT version FROM schema_migrations WHERE version = ?', [version])
        next if existing

        execute_script_file(file)
        execute('INSERT INTO schema_migrations (version) VALUES (?)', [version])
      end
    end

    def seed!(seeds_dir)
      Dir.glob(File.join(seeds_dir, '*.sql')).sort.each do |file|
        execute_script_file(file)
      end
    end
  end
end
