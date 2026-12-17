# millarian.com

A blog by [Curtis Miller][], co-founder of Velocity Labs, a [Ruby on Rails development company][].

[Curtis Miller]: https://millarian.com/
[Ruby on Rails development company]: http://velocitylabs.io/

## Dependencies

Dependencies follow a 14-day cooldown: only adopt versions published at least 14 days ago (gems, Ruby, Bundler, GitHub Actions), and pin anything newer, including transitive gems. A waiting period lets malicious releases get caught and yanked before we pick them up.

```bash
bin/check-cooldown   # fails if Gemfile.lock has a gem published in the last 14 days (CI runs it before every deploy)
bin/check-audit      # fails if a locked gem has a known vulnerability with a fix that's cleared the cooldown (needs bundler-audit)
```

- No Dependabot: update by hand with `bundle update --conservative <gems>`. When a gem's newest release is too new, pin below it in the Gemfile with a comment giving the date it clears.
- GitHub Actions are pinned to commit SHAs of releases at least 14 days old, with the version in a comment.
- In CI the audit only reports, so an advisory can't block a scheduled post. The daily Security audit workflow fails (and GitHub emails you) while an advisory has an adoptable fix. Nothing opens issues.
