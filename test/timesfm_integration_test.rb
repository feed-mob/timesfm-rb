# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path('../lib', __dir__)

require 'minitest/autorun'
require 'timesfm'

class TimesFMIntegrationTest < Minitest::Test
  def setup
    skip 'Python not available' unless python_available?
    skip 'TimesFM not installed' unless timesfm_available?
  end

  def test_basic_forecast
    result = TimesFM.forecast([1.0, 2.0, 3.0, 4.0, 5.0], count: 3)

    assert_instance_of TimesFM::ForecastResult, result
    assert result.forecasts.is_a?(Array)
    refute_empty result.forecasts
  end

  def test_forecast_with_hash_series
    series = {
      Date.parse('2024-01-01') => 100.0,
      Date.parse('2024-01-02') => 150.0,
      Date.parse('2024-01-03') => 200.0,
      Date.parse('2024-01-04') => 250.0,
      Date.parse('2024-01-05') => 300.0
    }

    result = TimesFM.forecast(series, count: 3)

    assert result.forecasts.is_a?(Array)
    refute_empty result.forecasts
  end

  def test_forecast_with_multiple_series
    series = [
      [1.0, 2.0, 3.0, 4.0, 5.0],
      [10.0, 20.0, 30.0, 40.0, 50.0]
    ]

    result = TimesFM.forecast(series, count: 3)

    assert_equal 2, result.forecasts.length
    assert_equal 3, result.forecasts[0].length
    assert_equal 3, result.forecasts[1].length
  end

  def test_forecaster_instance
    forecaster = TimesFM.new
    result = forecaster.forecast([1.0, 2.0, 3.0, 4.0, 5.0], 3)

    assert result.forecasts.is_a?(Array)
    refute_empty result.forecasts
  end

  def test_forecaster_with_custom_options
    forecaster = TimesFM.new(
      model: 'google/timesfm-2.5-200m-pytorch',
      context_length: 512
    )

    result = forecaster.forecast([1.0, 2.0, 3.0, 4.0, 5.0], 3)

    assert result.forecasts.is_a?(Array)
    refute_empty result.forecasts
  end

  def test_version_available
    refute_nil TimesFM::VERSION
  end

  private

  def python_available?
    system('python3 --version', out: File::NULL, err: File::NULL) ||
      system('python --version', out: File::NULL, err: File::NULL)
  end

  def timesfm_available?
    TimesFM.available?
  rescue StandardError
    false
  end
end
