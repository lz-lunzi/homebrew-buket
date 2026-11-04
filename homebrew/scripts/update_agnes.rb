#!/usr/bin/env ruby
# frozen_string_literal: true

# Container rubies (e.g. apt ruby 3.0 on ubuntu:22.04) run without a UTF-8
# locale and default external encoding to US-ASCII; any non-ASCII byte in a
# formula then raises ArgumentError on match/sub. Force UTF-8 everywhere.
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8

# Update Agnes Code (爱思办公) cask + formula + scoop manifest.
#
# 上游（cos-agnes-code.agnes-ai.cn，腾讯 COS）不发 GitHub release，CDN 只有
# unversioned latest 固定路径。版本与校验值全部取自 electron-updater 的三个
# yml feed（纯文本），按 AGENTS「校验值获取（禁止下载算哈希）」零下载：
#   latest-mac.yml   -> Casks/agnes-code.rb    (version only, sha256 :no_check)
#   latest.yml       -> bucket/agnes-code.json (version + 官方 sha512 base64 转 hex)
#   latest-linux.yml -> Formula/agnes-code.rb (version only, sha256 :no_check)
# 注意 Win/mac 与 Linux 发版节奏独立（Linux 历史性滞后），三端版本允许不一致。
#
# Usage: ruby homebrew/scripts/update_agnes.rb Casks/agnes-code.rb Formula/agnes-code.rb bucket/agnes-code.json

require "net/http"
require "uri"

BASE = "https://cos-agnes-code.agnes-ai.cn/release-cn/latest"

FEEDS = {
  cask:    { yml: "#{BASE}/latest-mac.yml",  artifact: "AgnesCode.dmg" },
  formula: { yml: "#{BASE}/latest-linux.yml", artifact: "AgnesCode.deb" },
  bucket:  { yml: "#{BASE}/latest.yml",      artifact: "AgnesCode-Setup.exe" },
}.freeze

def fetch(uri)
  uri = URI(uri) unless uri.is_a?(URI)
  Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", read_timeout: 300) do |http|
    req = Net::HTTP::Get.new(uri)
    req["User-Agent"] = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)"
    http.request(req)
  end
end

def yml_body(url)
  resp = fetch(url)
  abort "ERROR: #{url} returned #{resp.code}" unless resp.is_a?(Net::HTTPSuccess)
  resp.body
end

def version_from_yml(body)
  # 本机 Ruby 4.0.7 的 \A 锚点失效，统一用 ^/$（配 multiline）。
  m = body.match(/^version:\s*(\S+)\s*$/)
  abort "ERROR: no version: line in feed" unless m
  m[1]
end

# latest.yml 里该 artifact 的官方 sha512（base64）→ scoop 用 hex。
def sha512_hex_from_yml(body, artifact)
  m = body.match(%r{url:\s*#{Regexp.escape(artifact)}\s*\n\s*sha512:\s*(\S+)})
  abort "ERROR: no sha512 for #{artifact} in feed" unless m
  # unpack("m0") 是 base64 解码（pack 会反向再编码一遍）
  m[1].unpack1("m0").unpack1("H*")
end

cask_file, formula_file, bucket_file = ARGV
abort "usage: update_agnes.rb <cask_file> <formula_file> <bucket_file>" unless cask_file && formula_file && bucket_file

changed = []

FEEDS.each do |kind, cfg|
  kind_label = { cask: "Cask", formula: "Formula", bucket: "Scoop" }[kind]
  path = { cask: cask_file, formula: formula_file, bucket: bucket_file }[kind]
  text = File.read(path)
  feed = yml_body(cfg[:yml])
  new_version = version_from_yml(feed)

  cur = text.match(/^\s*"version":\s*"([^"]+)"/) || text.match(/^\s*version\s+"([^"]+)"/)
  cur = cur&.[](1)
  puts "#{kind_label}: current #{cur || "(none)"}, latest #{new_version}"

  next if cur == new_version

  if kind == :bucket
    # hash 一并换官方 sha512（base64 → hex，scoop 用 sha512:<hex> 前缀格式）
    hex = sha512_hex_from_yml(feed, cfg[:artifact])
    text.sub!(/^(\s*"version":\s*)"[^"]+"/) { "#{Regexp.last_match(1)}\"#{new_version}\"" }
    text.sub!(/^(\s*"hash":\s*")sha512:[^"]+"/) { "#{Regexp.last_match(1)}sha512:#{hex}\"" }
  else
    # cask/formula 均为 sha256 :no_check，只 bump 版本（URL 是 latest 固定路径）
    text.sub!(/^(\s*version\s+)("[^"]+")/) { "#{Regexp.last_match(1)}\"#{new_version}\"" }
  end
  File.write(path, text)
  changed << kind
  puts "#{kind_label}: updated to #{new_version}"
rescue StandardError => e
  warn "#{kind_label}: update failed: #{e.message}"
end

exit 0
