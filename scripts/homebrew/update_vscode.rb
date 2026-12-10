#!/usr/bin/env ruby
# frozen_string_literal: true

# Container rubies (e.g. apt ruby 3.0 on ubuntu:22.04) run without a UTF-8
# locale and default external encoding to US-ASCII; any non-ASCII byte in a
# formula then raises ArgumentError on match/sub. Force UTF-8 everywhere.
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8

# Update Formula/vscode.rb from the official VSCode update API.
#
# GET /api/update/<platform>/stable/<current-commit> returns the latest
# release for that platform: url (dbazure), productVersion and sha256hash —
# official metadata, no downloads. The current commit is read from the
# formula's existing url, so the API answers even before the formula has
# been bumped once.

require "json"

formula_file = ARGV[0]
abort "usage: update_vscode.rb <formula_file>" unless formula_file

content = File.read(formula_file)
changed = 0

# The formula's current commit id, from any dbazure url line.
commit = content[%r{/dbazure/download/stable/([0-9a-f]{40})/}, 1]
abort "formula has no dbazure commit id" unless commit

# Map formula url lines to the update-API platform, query the API, and
# rewrite each url+sha256 pair with the official url/sha256hash.
platform_map = {
  "code-stable-x64" => "linux-x64",
  "code-stable-arm64" => "linux-arm64",
}

new_version = nil
x64_url = nil
x64_sha = nil

platform_map.each do |token, api_plat|
  line_re = %r{(url ")[^"]*#{Regexp.escape(token)}[^"]*("\n\s*sha256 ")[^"]+(")}
  m = content.match(line_re)
  next unless m

  raw = `curl -fsSL --retry 3 --max-time 60 "https://update.code.visualstudio.com/api/update/#{api_plat}/stable/#{commit}"`
  abort "update api failed for #{api_plat} (#{$?.exitstatus})" unless $?.success?
  info = JSON.parse(raw)
  version = info["productVersion"]
  new_version ||= version
  x64_url, x64_sha = info["url"], info["sha256hash"] if api_plat == "linux-x64"
  url = info["url"]
  sha = info["sha256hash"]
  abort "api missing fields for #{api_plat}" if version.nil? || url.nil? || sha.nil?

  content.sub!(line_re) do
    "#{Regexp.last_match(1)}#{url}#{Regexp.last_match(2)}#{sha}#{Regexp.last_match(3)}"
  end
  puts "  #{api_plat}: #{version} -> #{sha[0, 12]}..."
  changed += 1
end

# Top-level block (url, version, sha256) must mirror the on_intel linux-x64
# pair. The top url is not adjacent to the top sha256 (version sits between),
# so rewrite the whole top block by line surgery instead of one regex.
lines = content.split("\n")
top_url_idx = lines.index { |l| l =~ /^  url ".*code-stable-x64/ }
if top_url_idx
  lines[top_url_idx] = "  url \"#{x64_url}\""
  # top sha256 is the first sha256 line after top_url_idx
  sha_idx = lines[(top_url_idx + 1)..].index { |l| l =~ /^  sha256 "/ } + top_url_idx + 1
  lines[sha_idx] = "  sha256 \"#{x64_sha}\""
  content = lines.join("\n")
  changed += 1
end

if new_version && (m = content.match(/^(  version ")[^"]+(")/))
  content.sub!(m[0], "#{m[1]}#{new_version}#{m[2]}")
  changed += 1
end

File.write(formula_file, content)
puts "Updated #{formula_file} (#{changed} substitutions)"
