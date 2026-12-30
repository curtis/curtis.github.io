#!/usr/bin/env ruby
# Generates a 1200x630 (rendered at 2x) link preview card for each post at img/social/<slug>.png.
# _plugins/social_cards.rb points a post's og:image at its card when one exists.
#
#   ruby _social/generate.rb          # new posts, or posts edited since their card was made
#   ruby _social/generate.rb --force  # every post
#
# Needs rsvg-convert and ImageMagick (brew install librsvg imagemagick).

require "yaml"
require "date"
require "cgi"
require "tmpdir"
require "fileutils"
require "base64"

ROOT = File.expand_path("..", __dir__)
FONTS = File.join(__dir__, "fonts")
OUT = File.join(ROOT, "img", "social")
# The about page Gravatar (site.gravatar_hash), saved locally so builds don't hit the network.
AVATAR = "data:image/png;base64,#{Base64.strict_encode64(File.binread(File.join(__dir__, "avatar.png")))}"
AVATAR_R = 46

WIDTH = 1200
HEIGHT = 630
PAD_X = 92
TEXT_WIDTH = WIDTH - PAD_X * 2
CHAR_WIDTH = 0.6 # JetBrains Mono advance width, in ems

BG = "#09090B"
BORDER = "#27272A"
TEXT = "#FAFAFA"
MUTED = "#A1A1AA"
ACCENT = "#4ADE80"

def wrap(text, max_chars)
  text.split(/\s+/).each_with_object([""]) do |word, lines|
    candidate = lines.last.empty? ? word : "#{lines.last} #{word}"
    if candidate.length <= max_chars || lines.last.empty?
      lines[-1] = candidate
    else
      lines << word
    end
  end
end

# Largest font size that fits the title in three lines (four as a last resort).
# A word longer than a line (like Capybara.disable_animation) can't wrap, so
# every line has to fit too, or it runs off the card.
def fit_title(title)
  [76, 68, 60, 54].each do |size|
    max_chars = (TEXT_WIDTH / (size * CHAR_WIDTH)).floor
    lines = wrap(title, max_chars)
    return [size, lines] if lines.size <= 3 && lines.all? { |line| line.length <= max_chars }
  end
  longest = title.split(/\s+/).map(&:length).max
  size = [48, (TEXT_WIDTH / (longest * CHAR_WIDTH)).floor].min
  [size, wrap(title, (TEXT_WIDTH / (size * CHAR_WIDTH)).floor)]
end

def esc(text)
  CGI.escapeHTML(text)
end

def svg_for(title:, date:, categories:)
  size, lines = fit_title(title)
  line_height = (size * 1.18).round
  block = line_height * (lines.size - 1) + size
  # Center the title block in the space between the header and the footer.
  first_baseline = 175 + ((330 - block) / 2.0).round + size

  title_lines = lines.each_with_index.map do |line, i|
    %(<text x="#{PAD_X}" y="#{first_baseline + i * line_height}" class="title" font-size="#{size}">#{esc(line)}</text>)
  end.join("\n  ")

  date_text = date.strftime("%b %-d, %Y")

  # Category pills sit at the right end of the footer line, sized from the monospace advance.
  pill_size = 22
  pill_pad = 18
  pill_gap = 12
  names = categories.first(3).map(&:to_s)
  widths = names.map { |name| (name.length * pill_size * CHAR_WIDTH).round + pill_pad * 2 }
  x = WIDTH - PAD_X - widths.sum - pill_gap * [names.size - 1, 0].max
  pills = names.zip(widths).map do |category, width|
    label = esc(category)
    pill = %(<rect x="#{x}" y="510" width="#{width}" height="42" rx="21" fill="#{ACCENT}" fill-opacity="0.12" stroke="#{ACCENT}" stroke-opacity="0.45"/>) +
           %(<text x="#{x + pill_pad}" y="539" font-size="#{pill_size}" font-weight="700" fill="#{ACCENT}">#{label}</text>)
    x += width + pill_gap
    pill
  end.join("\n  ")

  <<~SVG
    <svg xmlns="http://www.w3.org/2000/svg" width="#{WIDTH}" height="#{HEIGHT}" viewBox="0 0 #{WIDTH} #{HEIGHT}">
      <style>
        text { font-family: 'JetBrains Mono'; }
        .title { fill: #{TEXT}; font-weight: 700; }
      </style>
      <rect width="100%" height="100%" fill="#{BG}"/>
      <rect x="40.5" y="40.5" width="#{WIDTH - 81}" height="#{HEIGHT - 81}" fill="none" stroke="#{BORDER}"/>
      <text x="#{PAD_X}" y="132" font-size="34" font-weight="700"><tspan fill="#{ACCENT}">~/</tspan><tspan fill="#{TEXT}">millarian</tspan></text>
      <defs><clipPath id="face"><circle cx="#{WIDTH - PAD_X - AVATAR_R}" cy="116" r="#{AVATAR_R}"/></clipPath></defs>
      <image href="#{AVATAR}" x="#{WIDTH - PAD_X - AVATAR_R * 2}" y="#{116 - AVATAR_R}" width="#{AVATAR_R * 2}" height="#{AVATAR_R * 2}" clip-path="url(#face)" preserveAspectRatio="xMidYMid slice"/>
      <circle cx="#{WIDTH - PAD_X - AVATAR_R}" cy="116" r="#{AVATAR_R}" fill="none" stroke="#{ACCENT}" stroke-opacity="0.6" stroke-width="3"/>
      #{title_lines}
      <text x="#{PAD_X}" y="540" font-size="26" fill="#{MUTED}"><tspan fill="#{ACCENT}">$</tspan> #{esc(date_text)}</text>
      #{pills}
    </svg>
  SVG
end

def front_matter(path)
  raw = File.read(path)[/\A---\s*\n(.*?)\n---/m, 1] or return nil
  YAML.safe_load(raw, permitted_classes: [Date, Time]) || {}
end

def plain_title(title)
  text = CGI.unescapeHTML(title.to_s.gsub(/<[^>]+>/, "")).gsub(/\s+/, " ").strip
  # Curly quotes and apostrophes, to match how the site renders titles.
  text.gsub(/(^|[\s(\[])"/, "\\1\u201C").gsub('"', "\u201D")
      .gsub(/(^|[\s(\[])'/, "\\1\u2018").gsub("'", "\u2019")
end

force = ARGV.include?("--force")
FileUtils.mkdir_p(OUT)

Dir.mktmpdir do |tmp|
  conf = File.join(tmp, "fonts.conf")
  File.write(conf, <<~XML)
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "fonts.dtd">
    <fontconfig><dir>#{FONTS}</dir><cachedir>#{tmp}/cache</cachedir></fontconfig>
  XML
  env = { "FONTCONFIG_FILE" => conf, "PANGOCAIRO_BACKEND" => "fc" }

  made = 0
  Dir[File.join(ROOT, "_posts", "*.{html,md,markdown}")].sort.each do |path|
    slug = File.basename(path).sub(/\A\d{4}-\d{2}-\d{2}-/, "").sub(/\.[^.]+\z/, "")
    png = File.join(OUT, "#{slug}.png")
    next if !force && File.exist?(png) && File.mtime(png) >= File.mtime(path)

    data = front_matter(path) or next
    date = Date.parse(File.basename(path)[0, 10])
    svg = svg_for(title: plain_title(data["title"]), date: date, categories: Array(data["categories"]))

    svg_path = File.join(tmp, "#{slug}.svg")
    raw_png = File.join(tmp, "#{slug}.png")
    File.write(svg_path, svg)
    # Rendered at 2x (2400x1260) so the photo and text stay sharp on high-density screens.
    system(env, "rsvg-convert", "-z", "2", "-o", raw_png, svg_path, exception: true)
    # Flat background plus a small photo, so a 256-color palette keeps files small.
    system("magick", raw_png, "-strip", "-colors", "256", "PNG8:#{png}", exception: true)
    made += 1
  end

  puts "Generated #{made} card#{"s" unless made == 1} in img/social/"
end
