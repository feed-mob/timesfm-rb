$LOAD_PATH.unshift File.expand_path('../lib', __dir__)

require 'minitest/autorun'
require 'timesfm'

class TimesFMTest < Minitest::Test
  def test_version
    refute_nil TimesFM::VERSION
  end

  def test_new_creates_forecaster
    forecaster = TimesFM.new
    assert_instance_of TimesFM::Forecaster, forecaster
  end

  def test_forecast_result
    # Mock result
    result = TimesFM::ForecastResult.new(
      { forecasts: [[1.0, 2.0, 3.0]] },
      %w[2024-01-01 2024-01-02],
      3
    )

    assert_equal [[1.0, 2.0, 3.0]], result.forecasts
    assert_equal 3, result.horizon
  end

  def test_forecast_result_forecast_for
    result = TimesFM::ForecastResult.new(
      { forecasts: [[1.0, 2.0], [3.0, 4.0]] },
      nil,
      2
    )

    assert_equal [1.0, 2.0], result.forecast_for(0)
    assert_equal [3.0, 4.0], result.forecast_for(1)
  end

  def test_forecast_result_to_h
    result = TimesFM::ForecastResult.new(
      { forecasts: [[1.0, 2.0, 3.0]] },
      nil,
      3
    )

    hash = result.to_h
    assert_equal [[1.0, 2.0, 3.0]], hash[:forecasts]
  end

  def test_backend_initialization
    skip 'Python not available' unless python_available?

    backend = TimesFM::PythonBackend.new
    assert backend.healthy?
  rescue TimesFM::PythonBackend::Error
    skip 'TimesFM Python package not installed'
  end

  private

  def python_available?
    system('python3 --version', out: File::NULL, err: File::NULL) ||
      system('python --version', out: File::NULL, err: File::NULL)
  end
end
