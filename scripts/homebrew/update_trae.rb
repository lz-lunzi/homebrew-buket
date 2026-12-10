#!/usr/bin/env ruby
# frozen_string_literal: true

# Container rubies (e.g. apt ruby 3.0 on ubuntu:22.04) run without a UTF-8
# locale and default external encoding to US-ASCII; any non-ASCII byte in a
# formula then raises ArgumentError on match/sub. Force UTF-8 everywhere.
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8

# Update Formula/trae-cli.rb from the Trae CLI v2 release manifest.
#
# Usage: update_trae.rb <formula_file>
#
# The CDN publishes a JSON manifest at v2/public/stable/latest.json listing
# every platform artifact - a gzip'd single binary plus a "code mode host"
# sidecar - with its download URL and sha256. For each artifact whose
# filename appears in the formula (matched by the trailing filename in the
# url line), the url+sha256 pair is rewritten. Artifacts for platforms absent
# from the formula (e.g. macOS x86_64, Windows) are ignored.

require "json"
require "net/http"
require "uri"

formula_file = ARGV[0]
abort "usage: update_trae.rb <formula_file>" unless formula_file

base = "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli"
uri = URI("#{base}/v2/public/stable/latest.json")
response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) { |http| http.get(uri.request_uri) }
abort "manifest error: #{response.code}" unless response.is_a?(Net::HTTPSuccess)

manifest = JSON.parse(response.body)
version = manifest["version"]
abort "manifest has no version" if version.nil? || version.empty?
puts "Latest version: #{version}"

content = File.read(formula_file)
changed = 0

if (m = content.match(/^(  version ")[^"]+(")/))
  content.sub!(m[0], "#{m[1]}#{version}#{m[2]}")
  changed += 1
end

manifest["artifacts"].each do |artifact|
  entries = [[artifact["filename"], artifact["url"], artifact["sha256"]]]
  artifact.fetch("sidecars", []).each do |sidecar|
    entries << [sidecar["filename"], sidecar["url"], sidecar["sha256"]]
  end

  entries.each do |filename, url, sha256|
    next if filename.nil? || url.nil? || sha256.nil? || !content.include?(filename)

    line_re = /(url ")[^"]*#{Regexp.escape(filename)}("\n\s*sha256 ")[^"]+(")/
    if content.sub!(line_re) { "#{Regexp.last_match(1)}#{url}#{Regexp.last_match(2)}#{sha256}#{Regexp.last_match(3)}" }
      puts "  #{filename}: -> #{sha256[0, 12]}..."
      changed += 1
    else
      puts "  WARN: no url+sha256 pair for #{filename}"
    end
  end
end

File.write(formula_file, content)
puts "Updated #{formula_file} to version #{version} (#{changed} substitutions)"