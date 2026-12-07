# frozen_string_literal: true

module CbcModules
  module Academics
    def self.register(registry, db, auth)
      registry.register_module('academics', title: 'Academics & Curriculum', category: 'CORE')

      registry.get '/api/school-profile' do |ctx|
        auth.authenticate!(ctx[:headers])
        profile = db.query_one('SELECT * FROM school_profile WHERE id = 1')
        pathways = db.query('SELECT * FROM pathways ORDER BY id')
        { profile: profile, pathways: pathways }
      end

      registry.patch '/api/school-profile' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'DEPUTY_ACADEMICS', 'BOM_CHAIR')
        body = ctx[:body]

        enabled_ids = body['enabled_pathway_ids']
        if enabled_ids.is_a?(Array)
          raise CbcCore::UnprocessableError, 'At least one Senior School pathway must be enabled' if enabled_ids.empty?

          classification = case enabled_ids.uniq.length
                           when 3 then 'TRIPLE'
                           when 2 then 'DOUBLE'
                           else 'SINGLE'
                           end
          db.execute('UPDATE pathways SET enabled = 0')
          enabled_ids.uniq.each do |pid|
            db.execute('UPDATE pathways SET enabled = 1 WHERE id = ?', [pid.to_i])
          end
          db.execute('UPDATE school_profile SET pathway_classification = ? WHERE id = 1', [classification])
        end

        updatable = %w[school_name knec_centre_code nemis_code county sub_county school_category accommodation_type current_academic_year current_term motto]
        sets = []
        vals = []
        updatable.each do |col|
          next unless body.key?(col)

          sets << "#{col} = ?"
          vals << body[col]
        end
        unless sets.empty?
          sets << "updated_at = datetime('now')"
          db.execute("UPDATE school_profile SET #{sets.join(', ')} WHERE id = 1", vals)
        end

        auth.audit!(user, 'UPDATE_SCHOOL_PROFILE', 'school_profile', 1, 'Updated Senior School configuration')
        { profile: db.query_one('SELECT * FROM school_profile WHERE id = 1'), pathways: db.query('SELECT * FROM pathways ORDER BY id') }
      end

      registry.get '/api/curriculum' do |ctx|
        auth.authenticate!(ctx[:headers])
        pathways = db.query('SELECT * FROM pathways ORDER BY id')
        tracks = db.query('SELECT t.*, p.code AS pathway_code, p.name AS pathway_name FROM tracks t JOIN pathways p ON p.id = t.pathway_id ORDER BY t.id')
        learning_areas = db.query(<<~SQL)
          SELECT la.*, t.name AS track_name, t.pathway_id, p.code AS pathway_code
          FROM learning_areas la
          LEFT JOIN tracks t ON t.id = la.track_id
          LEFT JOIN pathways p ON p.id = t.pathway_id
          ORDER BY la.is_compulsory DESC, la.id ASC
        SQL
        voteheads = db.query('SELECT * FROM voteheads ORDER BY id')
        {
          pathways: pathways,
          tracks: tracks,
          learning_areas: learning_areas,
          voteheads: voteheads,
          knec_scale: CbcCore::Helpers::KNEC_SCALE
        }
      end

      registry.get '/api/bom' do |ctx|
        auth.authenticate!(ctx[:headers])
        { members: db.query('SELECT * FROM bom_members ORDER BY id') }
      end

      registry.post '/api/bom' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'BOM_CHAIR')
        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'full_name', 'role_title', 'committee', 'phone', 'term_start', 'term_end')

        id = db.insert(
          'INSERT INTO bom_members (full_name, role_title, committee, phone, email, term_start, term_end, status) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
          [b['full_name'], b['role_title'], b['committee'], b['phone'], b['email'].to_s, b['term_start'], b['term_end'], b['status'] || 'ACTIVE']
        )
        auth.audit!(user, 'CREATE_BOM_MEMBER', 'bom_members', id, b['full_name'])
        { member: db.query_one('SELECT * FROM bom_members WHERE id = ?', [id]) }
      end
    end
  end
end
