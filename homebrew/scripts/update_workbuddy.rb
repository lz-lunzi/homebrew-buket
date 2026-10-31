#!/usr/bin/env ruby
# frozen_string_literal: true

# Container rubies (e.g. apt ruby 3.0 on ubuntu:22.04) run without a UTF-8
# locale and default external encoding to US-ASCII; any non-ASCII byte in a
# formula then raises ArgumentError on match/sub. Force UTF-8 everywhere.
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8

# Update workbuddy (Linux formula + macOS cask + scoop manifest) from the
# official WorkBuddy update API (https://www.workbuddy.cn/v2/update).
#
# Version / download URL / sha256 all come from the API JSON — the package
# itself is NEVER downloaded to compute a checksum (the Linux deb alone is
# 400+ MB). Same no-download policy as update_multiarch.rb's digests.
#
# IMPORTANT: the API query must be the bare platform name. Passing a client
# version triggers the bounded upgrade path (version=1.0.0 -> 5.3.14,
# version=4.x -> 4.10.4) instead of the latest build; the cask was stuck on
# 5.3.14 for exactly this reason.
#
# Usage: update_workbuddy.rb [formula_file cask_file manifest_file]
# (defaults relative to the repo root; CI runs it after update_multiarch.rb)

require "json"
require "net/http"
require "uri"

API = "https://www.workbuddy.cn/v2/update".freeze

# API platform name -> the files/fields it feeds.
#   workbuddy-linux-x64-deb  → Formula 顶层 url/sha256/version
#   workbuddy-linux-arm64-deb → Formula on_arm url/sha256
#   workbuddy-darwin-arm64   → Cask version(csv)+arm sha256
#   workbuddy-darwin-x64     → Cask intel sha256
#   workbuddy-win32-x64-user → bucket version/url/hash
PLATFORMS = %w[
  workbuddy-linux-x64-deb
  workbuddy-linux-arm64-deb
  workbuddy-darwin-arm64
  workbuddy-darwin-x64
  workbuddy-win32-x64-user
].freeze

def fetch(platform)
  uri = URI("#{API}?platform=#{platform}")
  response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) do |http|
    http.get(uri.request_uri)
  end
  abort "API error: #{response.code} (#{platform})" unless response.is_a?(Net::HTTPSuccess)
  json = JSON.parse(response.body)
  { version: json["version"], url: json["url"], sha256: json["sha256hash"] }
end

def update_formula(path, data)
  content = File.read(path)
  original = content.dup  # 分开对象，sub! 原地改不能共用同一个 String

  x64 = data["workbuddy-linux-x64-deb"]
  arm64 = data["workbuddy-linux-arm64-deb"]
  if x64[:version] != arm64[:version]
    puts "  WARN: linux-x64 v#{x64[:version]} != linux-arm64 v#{arm64[:version]}"
  end
  if (m = content.match(/^(  version ")[^"]+(")/))
    content.sub!(m[0], "#{m[1]}#{x64[:version]}#{m[2]}")
  end

  # url "..." + sha256 "..." pairs（顶层 = url/version/sha256 三行相连；
  # on_arm = url/sha256 直接相连），按 url 行里的 WorkBuddy-<platform>-token
  # 定位（下载 URL 里是大写 WorkBuddy-，小写 token 只出现在 livecheck 行，
  # 别用 case-insensitive 误伤），url 与 sha256（及随手落在中间的 version）
  # 一并重写。
  %w[workbuddy-linux-x64-deb workbuddy-linux-arm64-deb].each do |plat|
    d = data[plat]
    token = Regexp.escape("WorkBuddy-#{plat.delete_prefix("workbuddy-")}")
    replaced =
      content.sub!(/(url ")([^"]*#{token}[^"]*)("\n\s*version ")[^"]+("\n\s*sha256 ")[^"]+(")/) do
        "#{Regexp.last_match(1)}#{d[:url]}#{Regexp.last_match(3)}#{d[:version]}" \
          "#{Regexp.last_match(4)}#{d[:sha256]}#{Regexp.last_match(5)}"
      end
    replaced ||=
      content.sub!(/(url ")([^"]*#{token}[^"]*)("\n\s*sha256 ")[^"]+(")/) do
        "#{Regexp.last_match(1)}#{d[:url]}#{Regexp.last_match(3)}#{d[:sha256]}#{Regexp.last_match(4)}"
      end
    if replaced
      puts "  #{plat}: -> v#{d[:version]}"
    else
      puts "  WARN: no url+sha256 pair for #{plat}"
    end
  end

  File.write(path, content) if content != original
  puts "  updated #{File.basename(path)} (linux -> v#{x64[:version]})"
end

def update_cask(path, data)
  arm = data["workbuddy-darwin-arm64"]
  x64 = data["workbuddy-darwin-x64"]
  content = File.read(path)
  original = content.dup  # 分开对象，sub! 原地改不能共用同一个 String

  if arm[:version] != x64[:version]
    puts "  WARN: darwin-arm64 v#{arm[:version]} != darwin-x64 v#{x64[:version]}"
  end
  # 两个 darwin 构建当前共用同一 build hash；csv 版本行存一份（url 模板共用）。
  build = arm[:url][/-(\h{8})\.zip$/, 1] || ""
  if (m = content.match(/^(  version ")[^"]+(")/))
    content.sub!(m[0], "#{m[1]}#{arm[:version]},#{build}#{m[2]}")
  end
  # 锚定 sha256 arm/intel 双行块，避免误伤 arch arm/intel 声明行
  content.sub!(/(sha256 arm:\s*")[^"]+(",\s*\n\s*intel:\s*")[^"]+(")/) do
    "#{Regexp.last_match(1)}#{arm[:sha256]}#{Regexp.last_match(2)}#{x64[:sha256]}#{Regexp.last_match(3)}"
  end

  File.write(path, content) if content != original
  puts "  updated #{File.basename(path)} (darwin -> v#{arm[:version]},#{build})"
end

def update_manifest(path, data)
  d = data["workbuddy-win32-x64-user"]
  content = File.read(path)
  original = content.dup  # 分开对象，sub! 原地改不能共用同一个 String

  # 主 "version" 字段（checkver/autoupdate 里没有同名键）
  content.sub!(/("version":\s*")([^"]+)(")/) do
    "#{Regexp.last_match(1)}#{d[:version]}#{Regexp.last_match(3)}"
  end
  # 主 url：须是「没有 $ 模板且带安装包 URL」的行，避开 autoupdate 模板与 hash.url；
  # API url 不带 #/dl.7z（NSIS强解后缀）由模板语义补回。
  content.sub!(/("url":\s*")([^\n$]*WorkBuddy-win32-x64-user[^\n$]*)(")/) do
    "#{Regexp.last_match(1)}#{d[:url]}#/dl.7z#{Regexp.last_match(3)}"
  end
  # 主 "hash"（autoupdate.hash 是对象，"hash": { 不会被字符串正则命中）
  content.sub!(/("hash":\s*")([0-9a-f]*)(")/) do
    "#{Regexp.last_match(1)}#{d[:sha256]}#{Regexp.last_match(3)}"
  end

  File.write(path, content) if content != original
  puts "  updated #{File.basename(path)} (win -> #{d[:version]})"
end

ROOT = File.expand_path("../..", __dir__)

data = PLATFORMS.to_h { |p| [p, fetch(p)] }
puts "== workbuddy <- official update API: linux v#{data['workbuddy-linux-x64-deb'][:version]} " \
     "darwin v#{data['workbuddy-darwin-arm64'][:version]} win v#{data['workbuddy-win32-x64-user'][:version]}"

formula  = ARGV[0] || File.join(ROOT, "Formula/workbuddy.rb")
cask     = ARGV[1] || File.join(ROOT, "Casks/workbuddy.rb")
manifest = ARGV[2] || File.join(ROOT, "bucket/workbuddy.json")

update_formula(formula, data) if File.exist?(formula)
update_cask(cask, data) if File.exist?(cask)
update_manifest(manifest, data) if File.exist?(manifest)
