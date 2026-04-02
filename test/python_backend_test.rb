$LOAD_PATH.unshift File.expand_path('../lib', __dir__)

require 'minitest/autorun'
require 'timesfm/python_backend'

class PythonBackendTest < Minitest::Test
  def test_initialization_with_defaults
    skip 'Python not available' unless python_available?

    backend = TimesFM::PythonBackend.new
    refute_nil backend.python_path
    refute_nil backend.cli_path
    assert File.exist?(backend.cli_path)
  rescue TimesFM::PythonBackend::Error
    skip 'TimesFM Python package not installed'
  end

  def test_initialization_with_custom_python_path
    backend = TimesFM::PythonBackend.new(python_path: 'python3')
    assert_equal 'python3', backend.python_path
  end

  def test_initialization_with_custom_cli_path
    custom_path = '/custom/path/to/cli.py'
    assert_raises(TimesFM::PythonBackend::Error) do
      TimesFM::PythonBackend.new(cli_path: custom_path)
    end
  end

  def test_find_python_from_env
    original = ENV['TIMESFM_PYTHON']
    # Use the current Python that has timesfm installed
    current_python = original || `which python3`.strip
    ENV['TIMESFM_PYTHON'] = current_python

    backend = TimesFM::PythonBackend.new
    assert_equal current_python, backend.python_path
  rescue TimesFM::PythonBackend::Error
    skip 'TimesFM Python package not installed'
  ensure
    ENV['TIMESFM_PYTHON'] = original
  end

  def test_build_request
    skip 'Python not available' unless python_available?

    backend = TimesFM::PythonBackend.new
    inputs = [[1.0, 2.0, 3.0]]

    request = backend.send(:build_request, inputs, 7, {})

    assert_equal inputs, request[:inputs]
    assert_equal 7, request[:horizon]
    assert_equal 'google/timesfm-2.5-200m-pytorch', request[:model]
    assert request[:normalize]
    refute request[:quantiles]
  rescue TimesFM::PythonBackend::Error
    skip 'TimesFM Python package not installed'
  end

  def test_parse_response
    skip 'Python not available' unless python_available?

    backend = TimesFM::PythonBackend.new
    json_response = '{"forecasts": [[1.0, 2.0, 3.0]]}'

    result = backend.send(:parse_response, json_response)

    assert_equal [[1.0, 2.0, 3.0]], result[:forecasts]
  rescue TimesFM::PythonBackend::Error
    skip 'TimesFM Python package not installed'
  end

  def test_parse_response_with_invalid_json
    skip 'Python not available' unless python_available?

    backend = TimesFM::PythonBackend.new

    assert_raises(TimesFM::PythonBackend::Error) do
      backend.send(:parse_response, 'invalid json')
    end
  rescue TimesFM::PythonBackend::Error
    skip 'TimesFM Python package not installed'
  end

  private

  def python_available?
    system('python3 --version', out: File::NULL, err: File::NULL) ||
      system('python --version', out: File::NULL, err: File::NULL)
  end
end
