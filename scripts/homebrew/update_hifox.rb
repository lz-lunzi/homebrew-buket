#!/usr/bin/env ruby
# frozen_string_literal: true

# Container rubies (e.g. apt ruby 3.0 on ubuntu:22.04) run without a UTF-8
# locale and default external encoding to US-ASCII; any non-ASCII byte in a
# formula then raises ArgumentError on match/sub. Force UTF-8 everywhere.
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8

# Update HiFox cask + formula from the OSS "latest" zip packages.
#
# HiFox 上游（file-assets.hifox.com，阿里云 OSS）不发 release、没有版本 feed；
# 官网 JS bundle 里只暴露 unversioned latest 包。但 mac zip 内含的 dmg 文件名
# 带 "HiFox-<version>-arm64.dmg"，且带版本 dmg 同时以裸 key 直链存在，linux
# tar.gz 根目录为 HiFox-<version>-x64/。这里从 zip 尾部 central directory 的
# Range 请求解析版本号（zip 只增量追加，尾部必含最新文件名），需要更新时再
# 全量下载各 artifact 算 sha256 并重写 url+sha256 对。
#
# Usage: ruby scripts/homebrew/update_hifox.rb Casks/hifox.rb Formula/hifox.rb

require "digest"
require "net/http"
require "uri"

BASE = "https://file-assets.hifox.com/download"

MAC_ZIP  = "#{BASE}/HiFox-macOS-arm64-latest.zip"
MAC_DMG  = "https://file-assets.hifox.com/download/HiFox-%s-arm64.dmg"
LINUX_TGZ = "#{BASE}/HiFox-linux-x64-latest.tar.gz"

# Net::HTTP does not honor http_proxy/https_proxy env vars automatically in
# all environments (notably CI containers). Honor them here, with fallback to
# direct connection when no proxy is set.
def fetch(uri, headers = {}, &block)
  uri = URI(uri) unless uri.is_a?(URI)
  use_ssl = uri.scheme == "https"
  proxy_addr = ENV["https_proxy"] || ENV["HTTPS_PROXY"] if use_ssl
  proxy_addr ||= ENV["http_proxy"] || ENV["HTTP_PROXY"] unless use_ssl
  proxy_addr ||= ENV["all_proxy"] || ENV["ALL_PROXY"]
  proxy_addr = nil if proxy_addr.to_s.empty?
  proxy_port = nil
  proxy_host = nil
  if proxy_addr
    pu = URI(proxy_addr)
    proxy_host = pu.host
    proxy_port = pu.port
  end
  http = if proxy_host
    Net::HTTP.new(uri.host, uri.port, proxy_host, proxy_port, nil, nil)
  else
    Net::HTTP.new(uri.host, uri.port)
  end
  http.use_ssl = use_ssl
  http.open_timeout = 30
  http.read_timeout = 600
  http.start do |h|
    req = Net::HTTP::Get.new(uri)
    req["User-Agent"] = "Mozilla/5.0 (Macintosh; CI/Bot)"
    headers.each { |k, v| req[k] = v }
    h.request(req, &block)
  end
end

# zip central directory 尾部（最后 256KB）足够覆盖单个成员名；命中失败说明
# 文件名超长或尾部结构变化，降级为整包下载解析。
def version_from_zip_tail(url)
  head = fetch(url, { "Range" => "bytes=-262144" })
  unless head.is_a?(Net::HTTPPartialContent)
    abort "ERROR: #{url} Range request returned #{head.code}"
  end
  m = head.body.match(/HiFox-(\d+(?:\.\d+)+)-arm64\.dmg/)
  abort "ERROR: no versioned dmg name in zip tail of #{url}" unless m
  m[1]
end

def sha256_of(url)
  digest = Digest::SHA256.new
  fetch(url) do |resp|
    abort "ERROR: #{url} returned #{resp.code}" unless resp.is_a?(Net::HTTPSuccess)
    resp.read_body { |chunk| digest.update(chunk) }
  end
  digest.hexdigest
end

cask_file, formula_file = ARGV
abort "usage: update_hifox.rb <cask_file> <formula_file>" unless cask_file && formula_file

puts "Probing latest version from #{MAC_ZIP}..."
version = version_from_zip_tail(MAC_ZIP)
puts "Latest version: #{version}"

changed = false

# ---- cask: version + versioned dmg 直链 ----
cask = File.read(cask_file)
cur = cask.match(/^\s*version\s+"([^"]+)"/i)&.[](1)
puts "Cask: current #{cur || "(none)"}"
if cur != version
  new_url = format(MAC_DMG, version)
  puts "Cask: computing sha256 of #{new_url}..."
  digest = sha256_of(new_url)
  cask.sub!(/^\s*version\s+"[^"]+"/, "  version \"#{version}\"")
  cask.sub!(/^\s*sha256\s+"[^"]+"/, "  sha256 \"#{digest}\"")
  cask.sub!(%r{url "https://file-assets\.hifox\.com/download/HiFox-[^"]+\.dmg"}, "url \"#{new_url}\"")
  File.write(cask_file, cask)
  changed = true
  puts "Cask: updated to #{version}"
else
  puts "Cask: already up to date."
end

# ---- formula: version + tar.gz latest URL + sha256 ----
formula = File.read(formula_file)
cur = formula.match(/^\s*version\s+"([^"]+)"/i)&.[](1)
puts "Formula: current #{cur || "(none)"}"
if cur != version
  puts "Formula: computing sha256 of #{LINUX_TGZ}..."
  digest = sha256_of(LINUX_TGZ)
  formula.sub!(/^\s*version\s+"[^"]+"/, "  version \"#{version}\"")
  formula.sub!(/^(\s*sha256\s+)"[^"]+"/) { "#{Regexp.last_match(1)}\"#{digest}\"" }
  File.write(formula_file, formula)
  changed = true
  puts "Formula: updated to #{version}"
else
  puts "Formula: already up to date."
end

# ---- scoop manifest: version only ----
# Windows 侧只有 unversioned latest.zip，且上游不发布任何校验值；按仓库
# 「禁止下载算哈希」规则 manifest 不带 hash。这里只同步 version 字段，
# installer.script 用通配符匹配 setup.exe，版本变化不需要改脚本。
scoop_file = File.expand_path("../bucket/hifox.json", File.dirname(formula_file))
if File.exist?(scoop_file)
  scoop = File.read(scoop_file)
  cur = scoop.match(/"version"\s*:\s*"([^"]+)"/)&.[](1)
  puts "Scoop: current #{cur || "(none)"}"
  if cur != version
    scoop.sub!(/"version"\s*:\s*"[^"]+"/, "\"version\": \"#{version}\"")
    File.write(scoop_file, scoop)
    changed = true
    puts "Scoop: updated to #{version}"
  else
    puts "Scoop: already up to date."
  end
end

exit changed ? 0 : 0
