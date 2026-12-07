# frozen_string_literal: true

module CbcCore
  # Plugin-style route & module registry enabling clean future feature additions.
  class ModuleRegistry
    Route = Struct.new(:method, :pattern, :param_names, :handler, keyword_init: true)

    def initialize
      @routes = []
      @registered_modules = []
    end

    def register_module(key, meta = {})
      @registered_modules << { key: key.to_s }.merge(meta)
    end

    def route(method, path_pattern, &block)
      param_names = []
      regex_str = path_pattern.gsub(/:([a-zA-Z_][a-zA-Z0-9_]*)/) do
        param_names << Regexp.last_match(1)
        '([^/]+)'
      end
      @routes << Route.new(
        method: method.to_s.upcase,
        pattern: /\A#{regex_str}\z/,
        param_names: param_names,
        handler: block
      )
    end

    def get(path, &b); route('GET', path, &b); end
    def post(path, &b); route('POST', path, &b); end
    def patch(path, &b); route('PATCH', path, &b); end
    def put(path, &b); route('PUT', path, &b); end
    def delete(path, &b); route('DELETE', path, &b); end

    def match(method, path)
      http_method = method.to_s.upcase
      @routes.each do |r|
        next unless r.method == http_method

        m = r.pattern.match(path)
        next unless m

        params = {}
        r.param_names.each_with_index { |name, idx| params[name] = m[idx + 1] }
        return [r.handler, params]
      end
      nil
    end
  end
end
