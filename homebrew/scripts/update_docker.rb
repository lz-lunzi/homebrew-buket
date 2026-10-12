#!/usr/bin/env ruby
# frozen_string_literal: true

# Update the docker-engine formula from Docker's official static binaries.
#
# Usage: update_docker.rb <formula_file>
#
# The static channel at download.docker.com publishes no checksums, so both
# architecture tarballs are downloaded and hashed locally. Set FORCE=1 to
# re-hash even when the formula is already at the latest version.

require "digest"
require "open-uri"
require "tempfile"

formula_file = ARGV[0]
abort "usage: update_docker.rb <formula_file>" unless formula_file

ARCHES = %w[x86_64 aarch64].freeze

listing = URI.open("https://download.docker.com/linux/static/stable/x86_64/", open_timeout: 15).read
version = listing.scan(/docker-(\d+(?:\.\d+)+)\.tgz/).map(&:first)
                 .max_by { |v| v.split(".").map(&:to_i) }
abort "no versions found in directory listing" unless version
puts "Latest version: #{version}"

content = File.read(formula_file)
if (m = content.match(/^  version "([^"]+)"/)) && m[1] == version && !ENV["FORCE"]
  puts "Already at #{version}, nothing to do"
  exit
end

changed = 0
if (m = content.match(/^(  version ")[^"]+(")/))
  content.sub!(m[0], "#{m[1]}#{version}#{m[2]}")
  changed += 1
end

ARCHES.each do |arch|
  url = "https://download.docker.com/linux/static/stable/#{arch}/docker-#{version}.tgz"
  sha256 = nil
  Tempfile.create("docker-static") do |tmp|
    URI.open(url, open_timeout: 30) { |resp| IO.copy_stream(resp, tmp) }
    sha256 = Digest::SHA256.file(tmp.path).hexdigest
  end

  line_re = /^(\s*)url "https:\/\/download\.docker\.com\/linux\/static\/stable\/#{arch}\/docker-[^"]+\.tgz"\n(\s*)sha256 "[^"]+"/
  if (line_m = content.match(line_re))
    content.sub!(line_m[0], "#{line_m[1]}url \"#{url}\"\n#{line_m[2]}sha256 \"#{sha256}\"")
    puts "  #{arch}: -> #{sha256[0, 12]}..."
    changed += 1
  else
    puts "  WARN: no url+sha256 pair for #{arch}"
  end
end

File.write(formula_file, content)
puts "Updated #{formula_file} to version #{version} (#{changed} substitutions)"
