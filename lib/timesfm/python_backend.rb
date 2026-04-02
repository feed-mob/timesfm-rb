require 'json'
require 'open3'
require 'tempfile'

module TimesFM
  # Handles communication with the Python TimesFM backend
  class PythonBackend
    class Error < StandardError; end
    class PythonError < Error; end
    class TimeoutError < Error; end

    attr_reader :python_path, :cli_path, :timeout

    # Default timeout for Python process (seconds)
    DEFAULT_TIMEOUT = 300

    def initialize(options = {})
      @python_path = options[:python_path] || find_python
      @timeout = options[:timeout] || DEFAULT_TIMEOUT
      @cli_path = options[:cli_path] || default_cli_path
      @gpu = options[:gpu] || false

      validate_environment!
    end

    # Generate forecasts from time series data
    # @param inputs [Array<Array<Float>>] Array of time series arrays
    # @param horizon [Integer] Number of steps to forecast
    # @param options [Hash] Additional forecast options
    # @return [Hash] Forecast results with keys: :forecasts, :quantile_forecasts
    def forecast(inputs, horizon, options = {})
      request = build_request(inputs, horizon, options)
      response = execute_command('forecast', request)
      parse_response(response)
    end

    # Get version information from Python backend
    # @return [Hash] Version information
    def version
      response = execute_command('version', {})
      parse_response(response)
    end

    # Check if Python environment is properly configured
    # @return [Boolean]
    def healthy?
      version
      true
    rescue Error
      false
    end

    private

    def find_python
      # Check for environment variable first
      return ENV['TIMESFM_PYTHON'] if ENV['TIMESFM_PYTHON']

      # Try common Python commands
      %w[python3 python].each do |cmd|
        return cmd if system("#{cmd} --version", out: File::NULL, err: File::NULL)
      end

      raise Error, 'Python not found. Set TIMESFM_PYTHON environment variable.'
    end

    def default_cli_path
      # Look for CLI in gem's exe directory
      gem_root = File.expand_path('../../exe/timesfm-python', __dir__)
      File.join(gem_root, 'timesfm_cli.py')
    end

    def validate_environment!
      raise Error, "TimesFM CLI not found at: #{@cli_path}" unless File.exist?(@cli_path)

      # Check Python can import timesfm
      check_cmd = "#{@python_path} -c 'import timesfm; print(\"OK\")'"
      output, status = Open3.capture2e(check_cmd)

      return if status.success? && output.include?('OK')

      raise Error, "TimesFM Python package not installed. Run: pip install timesfm\n#{output}"
    end

    def build_request(inputs, horizon, options)
      {
        inputs: inputs,
        horizon: horizon,
        model: options[:model] || 'google/timesfm-2.5-200m-pytorch',
        context_length: options[:context_length] || 1024,
        normalize: options.fetch(:normalize, true),
        quantiles: options.fetch(:quantiles, false),
        flip_invariance: options.fetch(:flip_invariance, true),
        infer_positive: options.fetch(:infer_positive, true),
        fix_quantile_crossing: options.fetch(:fix_quantile_crossing, true),
        timestamps: options[:timestamps]
      }
    end

    def execute_command(command, data)
      # Create temporary file for input data if needed
      input_file = nil

      cmd_parts = [@python_path, @cli_path, command]

      if command == 'forecast' && !data.empty?
        # Write data to temporary file
        input_file = Tempfile.new(['timesfm_input', '.json'])
        input_file.write(JSON.generate(data))
        input_file.close
        cmd_parts += ['--input', input_file.path]
        cmd_parts += ['--horizon', data[:horizon].to_s]
        cmd_parts += ['--context-length', data[:context_length].to_s]
        cmd_parts += ['--gpu'] if @gpu
      end

      cmd = cmd_parts.join(' ')

      begin
        stdout, stderr, status = Open3.capture3(cmd)

        unless status.success?
          error_msg = stderr.empty? ? stdout : stderr
          raise PythonError, "Python process failed: #{error_msg}"
        end

        stdout
      ensure
        input_file&.unlink
      end
    end

    def parse_response(response)
      return {} if response.nil? || response.empty?

      begin
        JSON.parse(response, symbolize_names: true)
      rescue JSON::ParserError => e
        raise Error, "Failed to parse Python response: #{e.message}\nResponse: #{response}"
      end
    end
  end
end
