#!/bin/sh
# Fails when the site lists a real app in _data/apps.yml while the contact email in
# _config.yml or the AdMob publisher id in _data/admob.yml is still a placeholder.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
cd "$root"
exec ruby -rdate -ryaml -e '
  def load(path)
    YAML.safe_load(File.read(path), permitted_classes: [Date])
  rescue StandardError => e
    abort("error: #{path}: #{e.message}")
  end
  apps = load("_data/apps.yml") || []
  abort("error: _data/apps.yml must be a list") unless apps.is_a?(Array)
  if apps.empty?
    puts "no apps listed in _data/apps.yml; placeholders allowed for now"
    exit 0
  end
  errors = []
  email = (load("_config.yml") || {})["contact_email"].to_s
  errors << "_config.yml contact_email is #{email.inspect}; set a real address" unless email =~ /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/
  pub = (load("_data/admob.yml") || {})["publisher_id"].to_s
  errors << "_data/admob.yml publisher_id is #{pub.inspect}; set the real pub-<16 digits> id" unless pub =~ /\Apub-[0-9]{16}\z/
  abort(errors.map { |e| "error: #{e}" }.join("\n")) unless errors.empty?
  puts "ok: #{apps.size} app(s) listed and contact email and publisher id are set"
'
