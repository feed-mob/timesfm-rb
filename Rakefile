require "bundler/gem_tasks"
require "rake/testtask"

Rake::TestTask.new(:test) do |t|
  t.libs << "test"
  t.libs << "lib"
  t.test_files = FileList["test/**/*_test.rb"]
end

task default: :test

namespace :vendor do
  desc "Install Python dependencies"
  task :python do
    python = ENV["TIMESFM_PYTHON"] || "python3"
    cli_dir = File.expand_path("exe/timesfm-python", __dir__)
    
    puts "Installing Python dependencies..."
    system("#{python} -m pip install -r #{cli_dir}/requirements.txt") || exit(1)
    puts "Python dependencies installed successfully."
  end
  
  desc "Install all dependencies"
  task all: [:python]
end

desc "Check if TimesFM is properly configured"
task :check do
  require_relative "lib/timesfm"
  
  if TimesFM.available?
    puts "✓ TimesFM is available and configured correctly"
    forecaster = TimesFM.new
    version = forecaster.version
    puts "  Python backend version: #{version.inspect}"
  else
    puts "✗ TimesFM is not available"
    puts "  Please run: bundle exec rake vendor:python"
    exit 1
  end
end
