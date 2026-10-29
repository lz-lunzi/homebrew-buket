#!/usr/bin/env ruby
# frozen_string_literal: true

# Container rubies (e.g. apt ruby 3.0 on ubuntu:22.04) run without a UTF-8
# locale and default external encoding to US-ASCII; any non-ASCII byte in a
# formula then raises ArgumentError on match/sub. Force UTF-8 everywhere.
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8

# Update Formula/cursor-cli.rb from the Cursor Agent CLI release.
#
# Usage: update_cursor.rb <formula_file>
#
# Cursor publishes no GitHub releases: the lab version (e.g.
# "2026.10.12-d47ca18") is pinned inside the official install script, and the
# unix artifacts live at
#   https://downloads.cursor.com/lab/<version>/<os>/<arch>/agent-cli-package.tar.gz
# for darwin/arm64, linux/x64 and linux/arm64.
#
# The generic bump loop in auto-update.yml skips formulas that use
# on_macos/on_linux blocks, so this dedicated script does the job like
# update_trae.rb: read the latest version from the install script, then rewrite
# every url+sha256 pair in the formula (matched by the "<os>/<arch>" segment)
# with freshly downloaded checksums.

require "digest"
require "net/http"
require "uri"

formula_file = ARGV[0]
abort "usage: update_cursor.rb <formula_file>" unless formula_file

INSTALL_SCRIPT = "https://cursor.com/install".freeze
LAB_BASE = "https://downloads.cursor.com/lab".freeze

def with_retry(what, attempts = 3)
  attempt = 0
  begin
    attempt += 1
    yield
  rescue Errno::ECONNRESET, Net::OpenTimeout, Net::ReadTimeout, SocketError, OpenSSL::SSL::SSLError,
         EOFError => e
    raise e if attempt >= attempts

    warn "#{what} failed (#{e.message}); retrying..."
    sleep 3
    retry
  end
end

def http_for(uri)
  Net::HTTP.new(uri.hostname, uri.port).tap do |http|
    http.use_ssl = uri.scheme == "https"
    http.open_timeout = 30
    http.read_timeout = 300
  end
end

def fetch_body(uri)
  with_retry("GET #{uri}") do
    http_for(uri).request(Net::HTTP::Get.new(uri.request_uri)) do |response|
      abort "request error for #{uri}: #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      return response.body
    end
  end
end

def sha256_of(uri)
  with_retry("download #{uri}") do
    digest = Digest::SHA256.new
    http_for(uri).request(Net::HTTP::Get.new(uri.request_uri)) do |response|
      abort "download error for #{uri}: #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      response.read_body { |chunk| digest.update(chunk) }
    end
    digest.hexdigest
  end
end

script = fetch_body(URI(INSTALL_SCRIPT))
unless (m = script.match(%r{downloads\.cursor\.com/lab/([\w.-]+)/}))
  abort "could not find the lab version in #{INSTALL_SCRIPT}"
end

version = m[1]
puts "Latest version: #{version}"

content = File.read(formula_file)
changed = 0

if (vm = content.match(/^(  version ")[^"]+(")/))
  content.sub!(vm[0], "#{vm[1]}#{version}#{vm[2]}")
  changed += 1
end

# Rewrite each url+sha256 pair: keep the "<os>/<arch>" segment from the current
# url so every platform entry is refreshed, and recompute the checksum.
# All groups are named on purpose: in Ruby, numbered groups are not usable
# together with named ones.
pair_re = %r{^(?<indent>[ \t]*)url "https://downloads\.cursor\.com/lab/[\w.-]+/(?<os>[^/]+)/(?<arch>[^/]+)/agent-cli-package\.tar\.gz"\n(?<sha_indent>[ \t]*)sha256 "[0-9a-f]{64}"}

content.gsub!(pair_re) do
  os = Regexp.last_match(:os)
  arch = Regexp.last_match(:arch)
  indent = Regexp.last_match(:indent)
  sha_indent = Regexp.last_match(:sha_indent)
  new_url = "#{LAB_BASE}/#{version}/#{os}/#{arch}/agent-cli-package.tar.gz"
  sha256 = sha256_of(URI(new_url))
  puts "  #{os}/#{arch}: -> #{sha256[0, 12]}..."
  changed += 1
  "#{indent}url \"#{new_url}\"\n#{sha_indent}sha256 \"#{sha256}\""
end

File.write(formula_file, content)
puts "Updated #{formula_file} to version #{version} (#{changed} substitutions)"
