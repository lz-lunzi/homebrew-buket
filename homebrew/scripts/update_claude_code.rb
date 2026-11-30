#!/usr/bin/env ruby
# frozen_string_literal: true

# Container rubies (e.g. apt ruby 3.0 on ubuntu:22.04) run without a UTF-8
# locale and default external encoding to US-ASCII; any non-ASCII byte in a
# formula then raises ArgumentError on match/sub. Force UTF-8 everywhere.
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8

# Update Formula/claude-code.rb from the official GCS release metadata.
#
# storage.googleapis.com/.../claude-code-releases/latest returns the version,
# and <version>/manifest.json lists each platform's official sha256 checksum.
# No downloads; metadata only.

require "json"
require "net/http"
require "uri"

formula_file = ARGV[0]
abort "usage: update_claude_code.rb <formula_file>" unless formula_file

formula_text = File.read(formula_file)
base_match = formula_text.match(%r{https://storage\.googleapis\.com/[^/"]+/claude-code-releases})
abort "formula has no claude-code-releases GCS url" unless base_match
BASE = base_match[0]

def get(path)
  uri = URI("#{BASE}/#{path}")
  resp = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) { |http| http.get(uri.request_uri) }
  abort "GCS error: #{resp.code} (#{path})" unless resp.is_a?(Net::HTTPSuccess)
  resp.body
end

version = get("latest").strip
abort "latest empty" if version.empty?
manifest = JSON.parse(get("#{version}/manifest.json"))
platforms = manifest["platforms"] || {}
puts "Latest version: #{version}"

content = formula_text
changed = 0

if (m = content.match(/^(  version ")[^"]+(")/))
  content.sub!(m[0], "#{m[1]}#{version}#{m[2]}")
  changed += 1
end

platforms.each do |plat, info|
  next unless info["checksum"]

  # Formula urls use "<version>/<platform>/claude"; sha256 follows the url.
  line_re = /(url ")[^"]*\/#{Regexp.escape(plat)}\/claude("\n\s*sha256 ")[^"]+(")/
  url = "#{BASE}/#{version}/#{plat}/claude"
  if content.sub!(line_re) { "#{Regexp.last_match(1)}#{url}#{Regexp.last_match(2)}#{info["checksum"]}#{Regexp.last_match(3)}" }
    puts "  #{plat}: -> #{info["checksum"][0, 12]}..."
    changed += 1
  end
end

File.write(formula_file, content)
puts "Updated #{formula_file} to version #{version} (#{changed} substitutions)"
