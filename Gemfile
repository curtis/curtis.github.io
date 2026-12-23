source "https://rubygems.org"

ruby "~> 4.0"

gem "jekyll", "~> 4.4"
gem "bigdecimal", "< 4.1.4" # Liquid 4 loads it, and it left the default gems in Ruby 3.4. 4.1.4+ is inside the 14-day cooldown until 2026-12-27
gem "logger"
gem "reverse_markdown"
gem "webrick"

group :jekyll_plugins do
  gem "jekyll-feed"
  gem "jekyll-paginate"
  gem "jekyll-redirect-from"
  gem "jekyll-seo-tag"
  gem "jekyll-sitemap"
end

# Pulled in by sass-embedded. 4.37.1+ is inside the 14-day cooldown until 2027-01-01
gem "google-protobuf", "< 4.37.1"
