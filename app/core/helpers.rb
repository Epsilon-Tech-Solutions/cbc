# frozen_string_literal: true

module CbcCore
  class HttpError < StandardError
    attr_reader :status

    def initialize(status, message)
      @status = status
      super(message)
    end
  end

  class BadRequestError < HttpError
    def initialize(msg); super(400, msg); end
  end

  class UnauthorizedError < HttpError
    def initialize(msg = 'Authentication required'); super(401, msg); end
  end

  class ForbiddenError < HttpError
    def initialize(msg = 'Insufficient permissions for this action'); super(403, msg); end
  end

  class NotFoundError < HttpError
    def initialize(msg = 'Record not found'); super(404, msg); end
  end

  class UnprocessableError < HttpError
    def initialize(msg); super(422, msg); end
  end

  module Helpers
    module_function

    # Official KNEC 8-Point CBC/CBE Achievement Scale
    KNEC_SCALE = [
      { min: 90.0, level: 'EE1', al: 8, points: 8, label: 'Exceeding Expectations 1 (Exceptional)' },
      { min: 75.0, level: 'EE2', al: 7, points: 7, label: 'Exceeding Expectations 2 (Very Good)' },
      { min: 58.0, level: 'ME1', al: 6, points: 6, label: 'Meeting Expectations 1 (Good)' },
      { min: 41.0, level: 'ME2', al: 5, points: 5, label: 'Meeting Expectations 2 (Fair/Satisfactory)' },
      { min: 31.0, level: 'AE1', al: 4, points: 4, label: 'Approaching Expectations 1 (Needs Improvement)' },
      { min: 21.0, level: 'AE2', al: 3, points: 3, label: 'Approaching Expectations 2 (Below Average)' },
      { min: 11.0, level: 'BE1', al: 2, points: 2, label: 'Below Expectations 1 (Well Below Average)' },
      { min: 0.0,  level: 'BE2', al: 1, points: 1, label: 'Below Expectations 2 (Minimal)' }
    ].freeze

    def knec_grade_for_percentage(pct)
      val = [[pct.to_f, 0.0].max, 100.0].min
      band = KNEC_SCALE.find { |b| val >= b[:min] } || KNEC_SCALE.last
      band.merge(percentage: val.round(2))
    end

    # KNEC Senior School 15-15-70 KCBE Certification Formula:
    # Grade 10 SBA (15%) + Grade 11 SBA (15%) + Grade 12 Summative (70%)
    def compute_kcbe_15_15_70(g10_pct, g11_pct, g12_pct)
      g10 = g10_pct.nil? ? nil : g10_pct.to_f
      g11 = g11_pct.nil? ? nil : g11_pct.to_f
      g12 = g12_pct.nil? ? nil : g12_pct.to_f

      weighted = 0.0
      total_weight = 0.0
      if g10
        weighted += g10 * 0.15
        total_weight += 0.15
      end
      if g11
        weighted += g11 * 0.15
        total_weight += 0.15
      end
      if g12
        weighted += g12 * 0.70
        total_weight += 0.70
      end

      return nil if total_weight.zero?

      projected = (weighted / total_weight).round(2)
      final_score = (g10 && g11 && g12) ? weighted.round(2) : nil
      band = knec_grade_for_percentage(final_score || projected)
      {
        g10_sba_pct: g10,
        g11_sba_pct: g11,
        g12_summative_pct: g12,
        coverage_weight_pct: (total_weight * 100).round(0),
        projected_pct: projected,
        final_kcbe_pct: final_score,
        performance_level: band[:level],
        achievement_points: band[:points],
        label: band[:label]
      }
    end

    # Enforces KICD Senior School subject rules:
    # Total 7 examinable subjects: 4 Compulsory Core + 3 Pathway Electives.
    def validate_subject_selection!(db, pathway_id, learning_area_ids)
      ids = Array(learning_area_ids).map(&:to_i).uniq
      raise UnprocessableError, "KICD Senior School requires exactly 7 learning areas (got #{ids.length})" unless ids.length == 7

      pathway = db.query_one('SELECT * FROM pathways WHERE id = ?', [pathway_id.to_i])
      raise UnprocessableError, 'Selected pathway does not exist' unless pathway
      raise UnprocessableError, "Pathway #{pathway['name']} is not enabled for this school" unless pathway['enabled'].to_i == 1

      placeholders = ids.map { '?' }.join(',')
      rows = db.query(<<~SQL, ids)
        SELECT la.*, t.pathway_id AS track_pathway_id
        FROM learning_areas la
        LEFT JOIN tracks t ON t.id = la.track_id
        WHERE la.id IN (#{placeholders})
      SQL
      raise UnprocessableError, 'One or more learning areas are invalid' unless rows.length == 7

      core = rows.select { |r| r['is_compulsory'].to_i == 1 }
      electives = rows.select { |r| r['core_group'] == 'ELECTIVE' }

      raise UnprocessableError, "Must select exactly 4 compulsory core subjects (English, Kiswahili/KSL, Maths, CSL); got #{core.length}" unless core.length == 4
      raise UnprocessableError, "Must select exactly 3 pathway electives; got #{electives.length}" unless electives.length == 3

      groups = core.map { |r| r['core_group'] }
      %w[ENGLISH KISWAHILI_KSL MATHEMATICS CSL].each do |req_group|
        raise UnprocessableError, "Missing compulsory core learning area group: #{req_group}" unless groups.include?(req_group)
      end

      math_subj = core.find { |r| r['core_group'] == 'MATHEMATICS' }
      if pathway['code'] == 'STEM' && math_subj['math_tier'] != 'CORE'
        raise UnprocessableError, 'STEM pathway learners must enroll in Core Mathematics (not Essential Mathematics)'
      end

      invalid_elective = electives.find { |e| e['track_pathway_id'].to_i != pathway_id.to_i }
      if invalid_elective
        raise UnprocessableError, "Elective '#{invalid_elective['name']}' does not belong to the #{pathway['name']} pathway"
      end

      rows
    end

    def require_fields!(payload, *fields)
      missing = fields.select { |f| payload[f].nil? || payload[f].to_s.strip.empty? }
      raise BadRequestError, "Missing required fields: #{missing.join(', ')}" unless missing.empty?
    end
  end
end
