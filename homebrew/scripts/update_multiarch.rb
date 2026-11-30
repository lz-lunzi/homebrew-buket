#!/usr/bin/env ruby
# frozen_string_literal: true

# Container rubies (e.g. apt ruby 3.0 on ubuntu:22.04) run without a UTF-8
# locale and default external encoding to US-ASCII; any non-ASCII byte in a
# formula then raises ArgumentError on match/sub. Force UTF-8 everywhere.
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8

# Update multi-architecture binary formulas from GitHub releases.
#
# Usage:
#   update_multiarch.rb                       # auto: scan Formula/*.rb for
#                                             # on_macos/on_linux blocks and
#                                             # detect the repo from URLs
#   update_multiarch.rb <file> <owner/repo>   # explicit single formula
#
# Version + sha256 come straight from the GitHub API release assets
# (assets[].digest), no tarball downloads. Asset names are parsed as
# "<pkg>-<version>-<arch>.<ext>" (version part optional), and the url line
# containing both <pkg> and <arch> has its url/sha256 pair rewritten;
# mirror lines between url and sha256 are preserved. A proxy prefix in
# front of github.com (ghfast.top/..., gh-proxy.com/...) is kept.

require "json"
require "net/http"
require "uri"

ASSET_RE = /^(?<pkg>.+?)[-_.]v?\d+(?:\.\d+)+(?:[-_.]\d+)*[-_.](?<arch>arm64|aarch64|x86_64|amd64|armhf|armv7l|arm|386|i686|x64|mac|linux|win32|win|universal)(?<build>\.(?:tar\.(?:gz|xz|bz2)|tgz|zip|exe|AppImage|dmg|deb|rpm))?$/i
PLAIN_RE = /^(?<pkg>.+?)-(?<arch>.+?)$/
REPO_RE = %r{github\.com/([\w.-]+/[\w.-]+?)(?:["'/]|\z)}
PAIR_RE = /^(\s*)url "([^"]+)"\n((?:\s*mirror "[^"]+"\n)*)(\s*)sha256 (?:"[^"]+"|:no_check)/

# Formulae with dedicated update scripts; update_multiarch must not touch them.
SKIP = %w[cline cursor-cli docker-engine octop trae-cli].freeze

def fetch_release(repo)
  # Ruby treats "" as truthy: an env var that is set but empty would send
  # "Authorization: Bearer " (blank) and GitHub answers 401. Only attach the
  # header for a non-blank token; repos here are public, so anonymous works.
  token = ENV["GITHUB_TOKEN"].to_s.strip
  headers = token.empty? ? {} : { "Authorization" => "Bearer #{token}" }
  uri = URI("https://api.github.com/repos/#{repo}/releases/latest")
  # FlClash 等仓库被 GitHub 重定向（301），必须跟随 Location，否则直接 abort
  fetch = lambda do |u, hdrs|
    resp = Net::HTTP.start(u.hostname, u.port, use_ssl: true) { |http| http.get(u.request_uri, hdrs) }
    tries = 0
    while resp.is_a?(Net::HTTPRedirection) && tries < 3
      u = URI(resp["location"])
      resp = Net::HTTP.start(u.hostname, u.port, use_ssl: true) { |http| http.get(u.request_uri, hdrs) }
      tries += 1
    end
    resp
  end
  response = fetch.call(uri, headers)
  if !response.is_a?(Net::HTTPSuccess) && !headers.empty?
    # Bad/expired token: retry anonymously before giving up.
    response = fetch.call(uri, {})
  end
  abort "GitHub API error: #{response.code} (#{repo})" unless response.is_a?(Net::HTTPSuccess)
  JSON.parse(response.body)
end

def update_formula(formula_file, repo)
  release = fetch_release(repo)
  assets = release["assets"]
  # Strip any non-digit prefix from the tag: v1.2.3, freebuff-v0.2.34, ...
  version = release["tag_name"].sub(/^[^0-9]*/, "")

  content = File.read(formula_file)
  puts "== #{File.basename(formula_file)} <- #{repo} @ #{version}"

  # Parse asset names into (pkg, arch) pairs up front so overlapping names can
  # be disambiguated when matching url lines: the plain "mac" asset must not
  # claim the "arm64-mac" line, "orca-linux" must not claim the
  # "orca-linux-arm64" line, etc.
  parsed = assets.filter_map do |asset|
    next if asset["name"].match?(/\.(blockmap|sha256|txt|json|ya?ml|sig|ipa|apk|ipk)$/i)
    m = asset["name"].match(ASSET_RE) || asset["name"].match(PLAIN_RE)
    next if m.nil?
    next if m[:pkg].match?(/sha256|checksum|latest|notice/i)

    [asset, m[:pkg], m[:arch]]
  end

  pairs_changed = 0
  parsed.each do |asset, pkg, arch|
    candidates = content.enum_for(:scan, PAIR_RE).map { Regexp.last_match }

    # A url line matches this asset when it contains both pkg and arch, and no
    # longer pkg-prefix / longer arch from another asset also appears in it.
    line_m = candidates.find do |cm|
      line = cm[2]
      next false unless line.include?(pkg) && line.include?(arch)

      # Extension guard: an asset must not claim a url line ending in a
      # different extension (e.g. KiroCrew-arm64.dmg vs -arm64.AppImage).
      asset_ext = asset["name"][/\.[^.]+$/]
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

    # Keep a proxy prefix (ghfast.top/...) in front of github.com if present.
    github_url = asset["browser_download_url"]
    prefix = line_m[2][/^(.+?)https?:\/\/github\.com/, 1]
    new_url = prefix ? "#{prefix}#{github_url}" : github_url
    sha256 = asset["digest"].to_s.sub(/^sha256:/, "")
    if sha256.empty?
      puts "  WARN: asset #{asset["name"]} has no digest"
      next
    end

    replacement = "#{line_m[1]}url \"#{new_url}\"\n#{line_m[3]}#{line_m[4]}sha256 \"#{sha256}\""
    next if content.sub!(line_m[0], replacement).nil?

    puts "  #{asset["name"]}: -> #{sha256[0, 12]}..."
    pairs_changed += 1
  end

  if pairs_changed.zero?
    puts "  skipped: no url+sha256 pair rewritten"
    return false
  end

  if (m = content.match(/^(  version ")[^"]+(")/))
    content.sub!(m[0], "#{m[1]}#{version}#{m[2]}")
  end
  File.write(formula_file, content)
  puts "  updated #{formula_file} to #{version} (#{pairs_changed} substitutions)"
  true
end

targets =
  if ARGV[0] && ARGV[1]
    [[ARGV[0], ARGV[1]]]
  elsif ARGV.empty?
    Dir.glob("Formula/*.rb").filter_map do |f|
      next if SKIP.include?(File.basename(f, ".rb"))

      text = File.read(f)
      next unless text.match?(/^\s*on_(?:macos|linux)\s+do\b/)
      # Prefer a repo taken from the formula URLs; proxy prefixes
      # (ghfast.top/https://github.com/...) are transparent to the scan.
      repo = text[REPO_RE, 1]
      next if repo.nil?

      [f, repo.sub(/\.git$/, "")]
    end
  else
    abort "usage: update_multiarch.rb [<formula_file> <owner/repo>]"
  end

changed = targets.sum { |file, repo| update_formula(file, repo) ? 1 : 0 }
puts "Updated #{changed}/#{targets.size} formula(e)"
