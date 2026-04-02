#!/usr/bin/env ruby

require 'bundler/setup'
require 'timesfm'

# Example: Simple time series forecasting

puts 'TimesFM Ruby Example'
puts '=' * 50

# Check if TimesFM is available
unless TimesFM.available?
  puts 'Error: TimesFM is not properly configured.'
  puts 'Please run: bundle exec rake vendor:python'
  exit 1
end

# Create sample time series data
# Using a simple trend + seasonality pattern
series = {
  Date.parse('2024-01-01') => 100.0,
  Date.parse('2024-01-02') => 105.0,
  Date.parse('2024-01-03') => 103.0,
  Date.parse('2024-01-04') => 110.0,
  Date.parse('2024-01-05') => 108.0,
  Date.parse('2024-01-06') => 115.0,
  Date.parse('2024-01-07') => 112.0,
  Date.parse('2024-01-08') => 120.0,
  Date.parse('2024-01-09') => 118.0,
  Date.parse('2024-01-10') => 125.0,
  Date.parse('2024-01-11') => 122.0,
  Date.parse('2024-01-12') => 130.0
}

puts "\nInput series:"
series.each do |date, value|
  puts "  #{date}: #{value}"
end

puts "\nForecasting 7 days ahead..."
puts '(This may take a moment while the model loads)'

begin
  result = TimesFM.forecast(series, count: 7)

  # forecasts is an array of arrays (one per input series)
  # For single series, we take the first element
  forecasts = result.forecasts.first

  puts "\nForecasts:"
  forecasts.each_with_index do |value, i|
    future_date = Date.parse('2024-01-12') + i + 1
    puts "  #{future_date}: #{value.round(2)}"
  end
rescue StandardError => e
  puts "Error: #{e.message}"
  puts e.backtrace.first(5).join("\n")
end
