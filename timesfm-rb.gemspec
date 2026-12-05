require_relative 'lib/timesfm/version'

Gem::Specification.new do |spec|
  spec.name = 'timesfm-rb'
  spec.version = TimesFM::VERSION
  spec.authors = ['FeedMob']
  spec.email = ['engineering@feedmob.com']

  spec.summary = 'Time series forecasting for Ruby using TimesFM'
  spec.description = "A Ruby wrapper for Google's TimesFM (Time Series Foundation Model) for time series forecasting"
  spec.homepage = 'https://github.com/feed-mob/timesfm-rb'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 2.7.0'

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = spec.homepage
  spec.metadata['changelog_uri'] = "#{spec.homepage}/blob/master/CHANGELOG.md"

  # Specify which files should be added to the gem when it is released.
  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (f == __FILE__) || f.match(%r{\A(?:(?:bin|test|spec|features)/|\.(?:git|circleci)|appveyor)})
    end
  end
  spec.bindir = 'exe'
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ['lib']

  # Python backend files
  spec.files += Dir['exe/timesfm-python/**/*']

  # Dependencies
  spec.add_dependency 'json', '>= 2', '< 4'

  # Development dependencies
  spec.add_development_dependency 'minitest', '~> 5.0'
  spec.add_development_dependency 'rake', '~> 13.0'
  spec.add_development_dependency 'rubocop', '~> 1.0'
end
