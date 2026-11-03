# Points each post's link preview (og:image / twitter:image) at its generated
# card in img/social/<slug>.png, made by `ruby _social/generate.rb`. A post with
# its own `image` in front matter keeps it; a post without a card keeps the
# site default. The hash form makes jekyll-seo-tag emit width, height and alt.
Jekyll::Hooks.register :posts, :pre_render do |post|
  site = post.site
  default = site.config.dig("defaults", 0, "values", "image")
  image = post.data["image"]
  next unless image.nil? || image == default

  card = "/img/social/#{post.data["slug"]}.png"
  next unless File.exist?(File.join(site.source, card))

  post.data["image"] = {
    "path" => card,
    "width" => 2400,
    "height" => 1260,
    "alt" => post.data["title"].to_s
  }
end
