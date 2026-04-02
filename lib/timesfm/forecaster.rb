require 'date'
require_relative 'python_backend'

module TimesFM
  # High-level API for time series forecasting
  class Forecaster
    attr_reader :backend, :options

    # Default options
    DEFAULTS = {
      model: 'google/timesfm-2.5-200m-pytorch',
      context_length: 1024,
      normalize: true,
      quantiles: false,
      flip_invariance: true,
      infer_positive: true,
      fix_quantile_crossing: true
    }.freeze

    # Initialize a new forecaster
    # @param options [Hash] Configuration options
    # @option options [String] :model Model name (default: "google/timesfm-2.5-200m-pytorch")
    # @option options [Integer] :context_length Maximum context length (default: 1024)
    # @option options [Boolean] :normalize Normalize inputs (default: true)
    # @option options [Boolean] :quantiles Include quantile forecasts (default: false)
    # @option options [Boolean] :gpu Use GPU acceleration (default: false)
    # @option options [String] :python_path Path to Python executable
    def initialize(options = {})
      @options = DEFAULTS.merge(options)
      @backend = PythonBackend.new(
        python_path: @options[:python_path],
        gpu: @options[:gpu]
      )
    end

    # Generate forecasts for time series data
    # @param series [Hash, Array] Time series data
    # @param horizon [Integer] Number of steps to forecast
    # @return [ForecastResult] Forecast results
    def forecast(series, horizon, forecast_options = {})
      inputs, timestamps = normalize_series(series)

      # Prepare inputs for backend
      backend_inputs = inputs.is_a?(Array) && inputs.first.is_a?(Array) ? inputs : [inputs]

      opts = @options.merge(forecast_options).merge(
        timestamps: timestamps
      )

      result = @backend.forecast(backend_inputs, horizon, opts)

      ForecastResult.new(result, timestamps, horizon)
    end

    # Simple class method for quick forecasting
    # @param series [Hash, Array] Time series data (Date/Time => value or Array of values)
    # @param count [Integer] Number of predictions to generate
    # @param options [Hash] Additional options
    # @return [Hash] Simple forecast results
    def self.forecast(series, count: 12, **options)
      forecaster = new(options)
      forecaster.forecast(series, count)
    end

    # Check if the backend is healthy
    # @return [Boolean]
    def healthy?
      @backend.healthy?
    end

    # Get version information
    # @return [Hash]
    def version
      @backend.version
    end

    private

    def normalize_series(series)
      timestamps = nil

      case series
      when Hash
        # Sort by key (date/timestamp)
        sorted = series.sort_by { |k, _| k }
        timestamps = sorted.map { |k, _| format_timestamp(k) }
        inputs = sorted.map { |_, v| v.to_f }
      when Array
        if series.first.is_a?(Hash)
          # Array of {timestamp => value} hashes
          timestamps = series.map { |h| format_timestamp(h.keys.first) }
          inputs = series.map { |h| h.values.first.to_f }
        elsif series.first.is_a?(Array)
          # Array of arrays (multiple time series)
          inputs = series
        else
          # Single array of values
          inputs = series.map(&:to_f)
        end
      else
        raise ArgumentError, 'Series must be a Hash or Array'
      end

      [inputs, timestamps]
    end

    def format_timestamp(ts)
      case ts
      when Date, Time, DateTime
        ts.to_s
      else
        ts.to_s
      end
    end
  end

  # Result object containing forecast data
  class ForecastResult
    attr_reader :raw_result, :timestamps, :horizon

    def initialize(result, timestamps, horizon)
      @raw_result = result
      @timestamps = timestamps
      @horizon = horizon
    end

    # Get point forecasts (mean predictions)
    # @return [Array<Float>]
    def forecasts
      @raw_result[:forecasts] || @raw_result['forecasts']
    end

    # Get quantile forecasts if available
    # @return [Array<Array<Float>>] or nil
    def quantile_forecasts
      @raw_result[:quantile_forecasts] || @raw_result['quantile_forecasts']
    end

    # Get forecast for a specific series (when forecasting multiple series)
    # @param index [Integer] Series index
    # @return [Array<Float>]
    def forecast_for(index)
      all = forecasts
      return nil unless all.is_a?(Array)

      all[index]
    end

    # Convert to simple hash format
    # @return [Hash]
    def to_h
      h = { forecasts: forecasts }
      h[:quantile_forecasts] = quantile_forecasts if quantile_forecasts
      h[:timestamps] = future_timestamps if timestamps
      h
    end

    # Generate future timestamps based on pattern in input timestamps
    # @return [Array<String>]
    def future_timestamps
      return nil unless timestamps && timestamps.length > 1

      # Try to detect frequency from existing timestamps
      last_ts = parse_timestamp(timestamps.last)

      # Simple approach: generate sequential dates
      (1..@horizon).map do |i|
        (last_ts + i).to_s
      end
    end

    private

    def parse_timestamp(ts)
      Date.parse(ts)
    rescue StandardError
      Time.parse(ts)
    rescue StandardError
      ts
    end
  end
end
