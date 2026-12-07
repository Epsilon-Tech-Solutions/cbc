# frozen_string_literal: true

require 'openssl'
require 'base64'
require 'json'
require 'securerandom'

module CbcCore
  class Auth
    SECRET_FALLBACK = 'cbc-senior-school-local-hmac-secret-2026'

    def initialize(db)
      @db = db
      @secret = ENV['CBC_AUTH_SECRET'] || SECRET_FALLBACK
    end

    def hash_password(password, salt = SecureRandom.hex(16))
      digest = OpenSSL::PKCS5.pbkdf2_hmac(password, salt, 10_000, 32, OpenSSL::Digest::SHA256.new)
      [salt, digest.unpack1('H*')]
    end

    def verify_password(password, salt, stored_hash)
      return false if salt.to_s.empty? || stored_hash.to_s.empty?

      _, computed = hash_password(password, salt)
      secure_compare(computed, stored_hash)
    end

    def issue_token(user)
      payload = {
        'uid' => user['id'],
        'username' => user['username'],
        'role' => user['role'],
        'full_name' => user['full_name'],
        'exp' => Time.now.to_i + (24 * 3600)
      }
      encoded = Base64.urlsafe_encode64(JSON.generate(payload), padding: false)
      sig = sign(encoded)
      "#{encoded}.#{sig}"
    end

    def verify_token(token)
      return nil if token.nil? || token.strip.empty?

      encoded, sig = token.strip.split('.', 2)
      return nil if encoded.nil? || sig.nil?
      return nil unless secure_compare(sign(encoded), sig)

      payload = JSON.parse(Base64.urlsafe_decode64(encoded))
      return nil if payload['exp'].to_i < Time.now.to_i

      @db.query_one('SELECT id, username, full_name, email, role, staff_id, active FROM users WHERE id = ? AND active = 1', [payload['uid']])
    rescue StandardError
      nil
    end

    def authenticate!(headers)
      auth_header = headers['authorization'] || headers['Authorization'] || ''
      token = auth_header.sub(/\ABearer\s+/i, '')
      user = verify_token(token)
      raise UnauthorizedError, 'Invalid or expired session token. Please sign in.' unless user

      user
    end

    def require_role!(user, *allowed_roles)
      allowed = allowed_roles.map(&:to_s)
      return true if user && (allowed.include?(user['role']) || user['role'] == 'ADMIN')

      raise ForbiddenError, "Role '#{user['role']}' is not authorized. Required: #{allowed.join(' or ')}"
    end

    def audit!(user, action, entity_type, entity_id = '', details = '')
      @db.execute(
        'INSERT INTO audit_logs (user_id, username, action, entity_type, entity_id, details) VALUES (?, ?, ?, ?, ?, ?)',
        [user ? user['id'] : nil, user ? user['username'] : 'system', action, entity_type, entity_id.to_s, details.to_s]
      )
    end

    def ensure_seed_users!
      seed_accounts = [
        { username: 'principal',   full_name: 'Dr. Grace Wanjiku Kamau',  role: 'PRINCIPAL',        staff_id: 1, email: 'principal@mwangaza.sc.ke' },
        { username: 'deputy',      full_name: 'Mr. Peter Otieno Odhiambo',role: 'DEPUTY_ACADEMICS', staff_id: 2, email: 'deputy@mwangaza.sc.ke' },
        { username: 'teacher',     full_name: 'Mr. David Kiprop Kosgei',  role: 'TEACHER',          staff_id: 3, email: 'dkosgei@mwangaza.sc.ke' },
        { username: 'bursar',      full_name: 'CPA Samuel Mutua Kioko',   role: 'BURSAR',           staff_id: 6, email: 'bursar@mwangaza.sc.ke' },
        { username: 'procurement', full_name: 'Ms. Faith Chebet Ngeno',   role: 'PROCUREMENT',      staff_id: 7, email: 'procurement@mwangaza.sc.ke' },
        { username: 'bomchair',    full_name: 'Eng. Bernard Njoroge',     role: 'BOM_CHAIR',        staff_id: nil, email: 'chair.bom@mwangaza.sc.ke' }
      ]

      seed_accounts.each do |acc|
        existing = @db.query_one('SELECT id FROM users WHERE username = ?', [acc[:username]])
        next if existing

        salt, pwd_hash = hash_password('cbc2026!')
        @db.execute(
          'INSERT INTO users (username, full_name, email, role, password_salt, password_hash, staff_id, active) VALUES (?, ?, ?, ?, ?, ?, ?, 1)',
          [acc[:username], acc[:full_name], acc[:email], acc[:role], salt, pwd_hash, acc[:staff_id]]
        )
      end
    end

    private

    def sign(data)
      OpenSSL::HMAC.hexdigest('SHA256', @secret, data)
    end

    def secure_compare(a, b)
      return false unless a.bytesize == b.bytesize

      left = a.unpack('C*')
      right = b.unpack('C*')
      diff = 0
      left.each_with_index { |byte, idx| diff |= byte ^ right[idx] }
      diff.zero?
    end
  end
end
