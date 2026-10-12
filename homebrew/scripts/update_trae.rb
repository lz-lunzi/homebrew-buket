#!/usr/bin/env ruby
# frozen_string_literal: true

# Update the trae-cli formula from the Trae CDN version endpoint.
#
# Usage: update_trae.rb <formula_file>
#
# The CDN exposes the latest version as plain text; platform tarballs follow
# the pattern trae-cli_<version>_<platform>.tar.gz. Digests are not published,
# so each tarball is downloaded and hashed locally.

require "digest"
require "open-uri"
require "tempfile"

formula_file = ARGV[0]
abort "usage: update_trae.rb <formula_file>" unless formula_file

base = "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli"
version = URI.open("#{base}/trae-cli_latest_version.txt", open_timeout: 15).read.strip.sub(/\Av/, "")
puts "Latest version: #{version}"

content = File.read(formula_file)
changed = 0

if (m = content.match(/^(  version ")[^"]+(")/))
  content.sub!(m[0], "#{m[1]}#{version}#{m[2]}")
  changed += 1
end

PLATFORMS = %w[darwin_arm64 linux_amd64].freeze
PLATFORMS.each do |platform|
  url = "#{base}/trae-cli_#{version}_#{platform}.tar.gz"
  sha256 = nil
  Tempfile.create("trae-cli") do |tmp|
    URI.open(url, open_timeout: 30) { |resp| IO.copy_stream(resp, tmp) }
    sha256 = Digest::SHA256.file(tmp.path).hexdigest
  end

  line_re = /^(\s*)url "[^"]*_#{Regexp.escape(platform)}[^"]*"\n(\s*)sha256 "[^"]+"/
  if (line_m = content.match(line_re))
    content.sub!(line_m[0], "#{line_m[1]}url \"#{url}\"\n#{line_m[2]}sha256 \"#{sha256}\"")
    puts "  #{platform}: -> #{sha256[0, 12]}..."
    changed += 1
  else
    puts "  WARN: no url+sha256 pair for #{platform}"
  end
end

File.write(formula_file, content)
puts "Updated #{formula_file} to version #{version} (#{changed} substitutions)"
