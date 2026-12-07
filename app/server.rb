# frozen_string_literal: true

require 'webrick'
require 'json'
require 'uri'
require_relative 'core/database'
require_relative 'core/helpers'
require_relative 'core/auth'
require_relative 'core/module_registry'
require_relative 'modules/dashboard'
require_relative 'modules/academics'
require_relative 'modules/students'
require_relative 'modules/assessments'
require_relative 'modules/staff'
require_relative 'modules/tenders'
require_relative 'modules/extensions'

class CbcApplication
  attr_reader :db, :auth, :registry, :root_dir

  MIME_TYPES = {
    '.html' => 'text/html; charset=utf-8',
    '.css'  => 'text/css; charset=utf-8',
    '.js'   => 'application/javascript; charset=utf-8',
    '.json' => 'application/json; charset=utf-8',
    '.svg'  => 'image/svg+xml',
    '.png'  => 'image/png',
    '.ico'  => 'image/x-icon'
  }.freeze

  def initialize(root_dir: File.expand_path('..', __dir__), db_path: nil)
    @root_dir = root_dir
    @db_path = db_path || ENV['CBC_DB_PATH'] || File.join(@root_dir, 'db', 'cbc_senior_school.sqlite3')
    @db = CbcCore::Database.new(@db_path)
    @auth = CbcCore::Auth.new(@db)
    @registry = CbcCore::ModuleRegistry.new
    bootstrap_database!
    register_core_and_domain_routes!
  end

  def bootstrap_database!
    @db.migrate!(File.join(@root_dir, 'db', 'migrations'))
    has_profile = @db.query_one('SELECT id FROM school_profile WHERE id = 1')
    @db.seed!(File.join(@root_dir, 'db', 'seeds')) unless has_profile
    @auth.ensure_seed_users!
  end

  def register_core_and_domain_routes!
    @registry.get '/api/health' do |_ctx|
      { status: 'ok', service: 'CBC Senior School Management System', time: Time.now.iso8601 }
    end

    @registry.get '/api/auth/demo-accounts' do |_ctx|
      accounts = @db.query('SELECT username, full_name, role, email FROM users WHERE active = 1 ORDER BY id ASC')
      { accounts: accounts }
    end

    @registry.post '/api/auth/login' do |ctx|
      b = ctx[:body]
      CbcCore::Helpers.require_fields!(b, 'username', 'password')
      user = @db.query_one('SELECT * FROM users WHERE username = ? AND active = 1', [b['username'].strip])
      raise CbcCore::UnauthorizedError, 'Invalid username or password' unless user
      unless @auth.verify_password(b['password'], user['password_salt'], user['password_hash'])
        raise CbcCore::UnauthorizedError, 'Invalid username or password'
      end

      token = @auth.issue_token(user)
      @auth.audit!(user, 'LOGIN', 'users', user['id'], "Role: #{user['role']}")
      {
        token: token,
        user: {
          id: user['id'],
          username: user['username'],
          full_name: user['full_name'],
          role: user['role'],
          email: user['email'],
          staff_id: user['staff_id']
        }
      }
    end

    @registry.get '/api/auth/me' do |ctx|
      user = @auth.authenticate!(ctx[:headers])
      { user: user }
    end

    CbcModules::Dashboard.register(@registry, @db, @auth)
    CbcModules::Academics.register(@registry, @db, @auth)
    CbcModules::Students.register(@registry, @db, @auth)
    CbcModules::Assessments.register(@registry, @db, @auth)
    CbcModules::Staff.register(@registry, @db, @auth)
    CbcModules::Tenders.register(@registry, @db, @auth)
    CbcModules::Extensions.register(@registry, @db, @auth)
  end

  def handle_request(req, res)
    path = req.path
    if path.start_with?('/api/')
      handle_api_request(req, res, path)
    else
      handle_static_request(req, res, path)
    end
  end

  def build_server(port: (ENV['CBC_PORT'] || 4567).to_i, bind_address: '127.0.0.1', quiet: false)
    logger = quiet ? WEBrick::Log.new('/dev/null') : WEBrick::Log.new($stderr, WEBrick::Log::INFO)
    access_log = quiet ? [] : [[$stderr, WEBrick::AccessLog::COMMON_LOG_FORMAT]]
    server = WEBrick::HTTPServer.new(
      Port: port,
      BindAddress: bind_address,
      Logger: logger,
      AccessLog: access_log
    )
    app = self
    server.mount_proc('/') do |req, res|
      app.handle_request(req, res)
    end
    server
  end

  private

  def handle_api_request(req, res, path)
    if req.request_method == 'OPTIONS'
      res.status = 204
      apply_cors_headers(res)
      return
    end

    matched = @registry.match(req.request_method, path)
    unless matched
      return render_json(res, 404, { error: "Endpoint not found: #{req.request_method} #{path}" })
    end

    handler, params = matched
    body = parse_json_body(req)
    headers = {}
    req.header.each { |k, v| headers[k] = v.is_a?(Array) ? v.first : v }
    query = parse_query(req.query_string)

    ctx = { params: params, query: query, body: body, headers: headers }
    result = handler.call(ctx)

    if ctx[:raw_response]
      raw = ctx[:raw_response]
      res.status = raw[:status] || 200
      res['Content-Type'] = raw[:content_type] || 'text/plain'
      res['Content-Disposition'] = "attachment; filename=\"#{raw[:filename]}\"" if raw[:filename]
      apply_cors_headers(res)
      res.body = raw[:body].to_s
    else
      render_json(res, 200, result)
    end
  rescue CbcCore::HttpError => e
    render_json(res, e.status, { error: e.message })
  rescue StandardError => e
    warn "[CBC API ERROR] #{e.class}: #{e.message}\n#{e.backtrace.first(5).join("\n")}"
    render_json(res, 500, { error: e.message })
  end

  def handle_static_request(_req, res, path)
    public_dir = File.join(@root_dir, 'public')
    rel = path == '/' ? 'index.html' : path.sub(%r{\A/+}, '')
    target = File.expand_path(rel, public_dir)

    unless target.start_with?(public_dir) && File.file?(target)
      target = File.join(public_dir, 'index.html')
    end

    unless File.file?(target)
      res.status = 404
      res.body = 'Not found'
      return
    end

    ext = File.extname(target).downcase
    res.status = 200
    res['Content-Type'] = MIME_TYPES[ext] || 'application/octet-stream'
    res['Cache-Control'] = 'no-cache'
    res.body = File.binread(target)
  end

  def parse_json_body(req)
    raw = req.body.to_s.strip
    return {} if raw.empty?

    JSON.parse(raw)
  rescue JSON::ParserError
    raise CbcCore::BadRequestError, 'Invalid JSON request payload'
  end

  def parse_query(qs)
    return {} if qs.nil? || qs.empty?

    URI.decode_www_form(qs).each_with_object({}) { |(k, v), acc| acc[k] = v }
  end

  def apply_cors_headers(res)
    res['Access-Control-Allow-Origin'] = '*'
    res['Access-Control-Allow-Headers'] = 'Content-Type, Authorization'
    res['Access-Control-Allow-Methods'] = 'GET, POST, PATCH, PUT, DELETE, OPTIONS'
  end

  def render_json(res, status, data)
    res.status = status
    res['Content-Type'] = 'application/json; charset=utf-8'
    apply_cors_headers(res)
    res.body = JSON.generate(data)
  end
end

if __FILE__ == $PROGRAM_NAME
  app = CbcApplication.new
  port = (ENV['CBC_PORT'] || 4567).to_i
  server = app.build_server(port: port)
  trap('INT') { server.shutdown }
  trap('TERM') { server.shutdown }
  puts "CBC Senior School Management System running on http://127.0.0.1:#{port}"
  server.start
end
