require_relative 'timesfm/version'
require_relative 'timesfm/python_backend'
require_relative 'timesfm/forecaster'

# Simple entry point for the TimesFM gem
module TimesFM
  class << self
    # Simple forecast method (similar to Prophet.forecast)
    # @param series [Hash, Array] Time series data
    # @param count [Integer] Number of predictions to generate
    # @param options [Hash] Additional options
    def forecast(series, count: 12, **options)
      Forecaster.forecast(series, count: count, **options)
    end

    # Create a new forecaster instance
    # @param options [Hash] Configuration options
    # @return [Forecaster]
    def new(**options)
      Forecaster.new(options)
    end

    # Check if TimesFM is properly configured
    # @return [Boolean]
    def available?
      Forecaster.new.healthy?
    rescue StandardError
      false
    end
  end
end
