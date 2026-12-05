source 'https://rubygems.org'
gem 'concurrent-ruby'
gem 'fileutils'
gem 'ginseng-core', github: 'pooza/ginseng-core', tag: 'v7.2.0', require: 'ginseng'
gem 'mysql2'
gem 'optparse'
gem 'parallel'
gem 'pg'
gem 'sentry-ruby'

group :development do
  # ⚠ 参照は SHA で固定する。タグは付け替えられるため（pooza/ginseng-style#75）。
  # 末尾のコメントは人が読むためのもので、検査には使わない。
  gem 'ginseng-style', github: 'pooza/ginseng-style',
    ref: '19506d0db19443974867f03849b6be1fcadf9c9e', require: false # v1.1.16
  gem 'ricecream'
  gem 'test-unit'
end
