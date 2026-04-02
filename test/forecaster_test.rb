$LOAD_PATH.unshift File.expand_path('../lib', __dir__)

require 'minitest/autorun'
require 'timesfm/forecaster'

class ForecasterTest < Minitest::Test
  def setup
    @forecaster = TimesFM::Forecaster.new
  end

  def test_default_options
    assert_equal 'google/timesfm-2.5-200m-pytorch', @forecaster.options[:model]
    assert_equal 1024, @forecaster.options[:context_length]
    assert @forecaster.options[:normalize]
    refute @forecaster.options[:quantiles]
  end

  def test_custom_options
    forecaster = TimesFM::Forecaster.new(
      model: 'custom-model',
      context_length: 512,
      quantiles: true
    )

    assert_equal 'custom-model', forecaster.options[:model]
    assert_equal 512, forecaster.options[:context_length]
    assert forecaster.options[:quantiles]
  end

  def test_normalize_series_with_hash
    series = {
      Date.parse('2024-01-02') => 100.0,
      Date.parse('2024-01-01') => 50.0,
      Date.parse('2024-01-03') => 150.0
    }

    inputs, timestamps = @forecaster.send(:normalize_series, series)

    assert_equal [50.0, 100.0, 150.0], inputs
    assert_equal %w[2024-01-01 2024-01-02 2024-01-03], timestamps
  end

  def test_normalize_series_with_array
    series = [100.0, 150.0, 200.0]

    inputs, timestamps = @forecaster.send(:normalize_series, series)

    assert_equal [100.0, 150.0, 200.0], inputs
    assert_nil timestamps
  end

  def test_normalize_series_with_array_of_arrays
    series = [[100.0, 150.0], [200.0, 250.0]]

    inputs, timestamps = @forecaster.send(:normalize_series, series)

    assert_equal [[100.0, 150.0], [200.0, 250.0]], inputs
    assert_nil timestamps
  end
end
