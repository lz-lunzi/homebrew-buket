# frozen_string_literal: true

# Update the serena formula from the serena-agent PyPI JSON API.
#
# serena is a Virtualenv formula, which scripts/bump_packages.py skips, and
# upstream does not use GitHub releases for the wheel, so it needs this
# dedicated updater. The digest comes straight from PyPI (files[].digests.sha256),
# no artifact download.

# Container ruby without UTF-8 locale: formula contains Chinese comments,
# File.read defaults to US-ASCII and match/sub raises ArgumentError.
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8

require "json"
require "net/http"
require "uri"

FORMULA = ARGV[0] || abort("usage: update_serena.rb <formula_file>")
PYPI = "https://pypi.org/pypi/serena-agent/json"

body = Net::HTTP.start(URI(PYPI).hostname, URI(PYPI).port, use_ssl: true) do |http|
  http.get(URI(PYPI).request_uri)
end
abort "PyPI API error: #{body.code}" unless body.is_a?(Net::HTTPSuccess)
data = JSON.parse(body.body)
version = data["info"]["version"]
wheel = data["urls"].find { |u| u["packagetype"] == "bdist_wheel" && u["filename"].include?("py3-none-any") }
abort "no py3-none-any wheel for serena-agent #{version}" unless wheel

content = File.read(FORMULA)
m = content.match(%r{url "https://github.com/oraios/serena/releases/download/[^"]+?"})
abort "serena url line not found" unless m
new_url = wheel["url"]
new_sha = wheel["digests"]["sha256"]
if content.include?(new_url)
  puts "serena already at #{version}"
  exit 0
end
content.sub!(m[0], "url \"#{new_url}\"")
m2 = content.match(/sha256 "[0-9a-fA-F]{64}"/)
abort "serena sha256 line not found" unless m2
content.sub!(m2[0], "sha256 \"#{new_sha}\"")
File.write(FORMULA, content)
puts "updated #{FORMULA} to #{version}"
