#!/usr/bin/env ruby
# frozen_string_literal: true

# Container rubies (e.g. apt ruby 3.0 on ubuntu:22.04) run without a UTF-8
# locale and default external encoding to US-ASCII; any non-ASCII byte in a
# formula then raises ArgumentError on match/sub. Force UTF-8 everywhere.
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8

# Update multi-architecture binary formulas from GitHub releases.
#
# Usage: update_multiarch.rb <formula_file> <github_owner/repo>
# Example: update_multiarch.rb Formula/omp.rb can1357/oh-my-pi
#
# Formula URLs usually interpolate the version (v#{version}), so asset names
# cannot be matched literally. Asset names are parsed as
# "<pkg>-<version>-<arch>.<ext>" (version part optional), and the url line
# containing both <pkg> and <arch> has its url/sha256 pair rewritten.

require "json"
require "net/http"
require "uri"

ASSET_RE = /\A(?<pkg>.+?)-v?\d+(?:\.\d+)+-(?<arch>.+?)\.(?:tar\.(?:gz|xz|bz2)|tgz|zip|exe|AppImage|dmg|deb|rpm)\z/i
PLAIN_RE = /\A(?<pkg>.+?)-(?<arch>.+?)\z/

formula_file, repo = ARGV
abort "usage: update_multiarch.rb <formula_file> <owner/repo>" unless formula_file && repo

token = ENV["GITHUB_TOKEN"]
headers = token ? { "Authorization" => "Bearer #{token}" } : {}
uri = URI("https://api.github.com/repos/#{repo}/releases/latest")
response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) { |http| http.get(uri.request_uri, headers) }
abort "GitHub API error: #{response.code}" unless response.is_a?(Net::HTTPSuccess)

release = JSON.parse(response.body)
version = release["tag_name"].sub(/^v/, "")
assets = release["assets"]
puts "Latest version: #{version}"
puts "Assets: #{assets.map { |a| a["name"] }.join(", ")}"

content = File.read(formula_file)
changed = 0

# Update version field
if (m = content.match(/^(  version ")[^"]+(")/))
  content.sub!(m[0], "#{m[1]}#{version}#{m[2]}")
  changed += 1
end

# Parse asset names into (pkg, arch) pairs up front so overlapping names can
# be disambiguated when matching url lines: the plain "mac" asset must not
# claim the "arm64-mac" line, "orca-linux" must not claim the
# "orca-linux-arm64" line, etc.
parsed = assets.map do |asset|
  name = asset["name"]
  next if name.end_with?(".blockmap", ".sha256", ".txt")

  m = name.match(ASSET_RE) || name.match(PLAIN_RE)
  next if m.nil?
  # Skip non-binary assets (SHA256SUMS, checksums, yml manifests, notices)
  next if m[:pkg].match?(/sha256|checksum|latest|notice/i)

  [asset, m[:pkg], m[:arch]]
end.compact

pair_re = /^(\s*)url "([^"]+)"\n(\s*)sha256 (?:"[^"]+"|:no_check)/

parsed.each do |asset, pkg, arch|

  url = asset["browser_download_url"]
  sha256 = asset["digest"].sub(/^sha256:/, "")

  candidates = content.enum_for(:scan, pair_re).map { Regexp.last_match }

  # A url line matches this asset when it contains both pkg and arch, and no
  # longer pkg-prefix / longer arch from another asset also appears in it.
  line_m = candidates.find do |cm|
    line = cm[2]
    next false unless line.include?(pkg) && line.include?(arch)

    # Extension guard: an asset must not claim a url line ending in a
    # different extension (e.g. KiroCrew-arm64.dmg vs -arm64.AppImage).
    asset_ext = asset["name"][/\.[^.]+\z/]
    next false if asset_ext && !line.end_with?(asset_ext)

    parsed.none? do |_, pkg2, arch2|
      next false if pkg2 == pkg && arch2 == arch

      (pkg2.length > pkg.length && pkg2.start_with?(pkg) && line.include?(pkg2)) ||
        (arch2.length > arch.length && line.include?(arch2))
    end
  end

  unless line_m
    puts "  WARN: no url+sha256 pair matches #{asset["name"]} (pkg=#{pkg} arch=#{arch})"
    next
  end

  content.sub!(line_m[0], "#{line_m[1]}url \"#{url}\"\n#{line_m[3]}sha256 \"#{sha256}\"")
  puts "  #{asset["name"]}: -> #{sha256[0, 12]}..."
  changed += 1
end

File.write(formula_file, content)
puts "Updated #{formula_file} to version #{version} (#{changed} substitutions)"
