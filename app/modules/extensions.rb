# frozen_string_literal: true

require 'json'

module CbcModules
  module Extensions
    def self.register(registry, db, auth)
      registry.register_module('extensions', title: 'Extensions & Future Modules', category: 'CORE')

      registry.get '/api/modules' do |ctx|
        auth.authenticate!(ctx[:headers])
        modules = db.query('SELECT * FROM system_modules ORDER BY category ASC, id ASC')
        { modules: modules }
      end

      registry.patch '/api/modules/:key' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'BOM_CHAIR', 'ADMIN')
        key = ctx[:params]['key']
        mod = db.query_one('SELECT * FROM system_modules WHERE module_key = ?', [key])
        raise CbcCore::NotFoundError, 'Module not found' unless mod
        raise CbcCore::UnprocessableError, 'Core government compliance modules cannot be disabled' if mod['category'] == 'CORE' && ctx[:body]['enabled'] == false

        enabled = ctx[:body].key?('enabled') ? (ctx[:body]['enabled'] ? 1 : 0) : mod['enabled']
        config_json = ctx[:body]['config'].is_a?(Hash) ? JSON.generate(ctx[:body]['config']) : mod['config_json']

        db.execute('UPDATE system_modules SET enabled = ?, config_json = ? WHERE module_key = ?', [enabled, config_json, key])
        auth.audit!(user, 'TOGGLE_EXTENSION_MODULE', 'system_modules', key, "enabled=#{enabled}")
        { module: db.query_one('SELECT * FROM system_modules WHERE module_key = ?', [key]) }
      end
    end
  end
end
