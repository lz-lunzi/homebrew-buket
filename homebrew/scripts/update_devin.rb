#!/usr/bin/env ruby
# frozen_string_literal: true

# Container rubies (e.g. apt ruby 3.0 on ubuntu:22.04) run without a UTF-8
# locale and default external encoding to US-ASCII; any non-ASCII byte in a
# formula then raises ArgumentError on match/sub. Force UTF-8 everywhere.
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8

# Update Formula/devin.rb from the official CLI manifest.
#
# static.devin.ai publishes current/manifest.json with the version and, per
# platform, the artifact URL and its official sha256 — metadata only.
#
# The formula urls embed the version twice (cli/<ver>/ path and
# devin-<ver>-<plat> filename), so instead of patching them piecemeal we map
# each formula url line to its platform key (the trailing "<plat>.tar.gz"
# suffix) and rewrite the whole url+sha256 pair from the manifest.

require "json"

formula_file = ARGV[0]
abort "usage: update_devin.rb <formula_file>" unless formula_file

# curl honours http(S)_proxy; Net::HTTP does not.
raw = `curl -fsSL --retry 3 --max-time 60 https://static.devin.ai/cli/current/manifest.json`
abort "manifest fetch failed (#{$?.exitstatus})" unless $?.success?
manifest = JSON.parse(raw)
version = manifest["version"]
platforms = manifest["platforms"] || {}
abort "manifest has no version/platforms" if version.nil? || platforms.empty?
puts "Latest version: #{version}"

content = File.read(formula_file)
changed = 0

if (m = content.match(/^(  version ")[^"]+(")/))
  content.sub!(m[0], "#{m[1]}#{version}#{m[2]}")
  changed += 1
end

platforms.each do |plat, info|
  next if info["url"].nil? || info["sha256"].nil?

  # The formula urls end with "devin-<ver>-<plat>.tar.gz"; match by platform
  # suffix so both the cli path and the filename are taken from the manifest.
  line_re = %r{(url ")[^"]*#{Regexp.escape(plat)}\.tar\.gz("\n\s*sha256 ")[^"]+(")}
  if content.sub!(line_re) do
       "#{Regexp.last_match(1)}#{info["url"]}#{Regexp.last_match(2)}#{info["sha256"]}#{Regexp.last_match(3)}"
     end
    puts "  #{plat}: -> #{info["sha256"][0, 12]}..."
    changed += 1
  end
end

File.write(formula_file, content)
puts "Updated #{formula_file} to version #{version} (#{changed} substitutions)"
