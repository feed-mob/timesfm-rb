#!/usr/bin/env python3
"""
TimesFM CLI wrapper for Ruby integration.

This script provides a command-line interface for TimesFM forecasting,
designed to be spawned from Ruby processes.

Usage:
    python timesfm_cli.py <command> [options]

Commands:
    forecast    Generate forecasts from time series data
    version     Print version information
"""

import argparse
import json
import sys
import numpy as np
from pathlib import Path

# Add the package directory to the path for imports
try:
    import timesfm
except ImportError:
    print(json.dumps({"error": "timesfm package not installed. Run: pip install timesfm"}), file=sys.stderr)
    sys.exit(1)


def load_timeseries(data):
    """Load time series data from JSON input."""
    if isinstance(data, list):
        return np.array(data, dtype=np.float32)
    elif isinstance(data, dict):
        # Handle timestamp -> value mapping
        values = list(data.values())
        return np.array(values, dtype=np.float32)
    else:
        return np.array([data], dtype=np.float32)


def format_output(forecasts, quantile_forecasts=None, timestamps=None):
    """Format forecast output as JSON-serializable dict."""
    result = {
        "forecasts": forecasts.tolist() if hasattr(forecasts, 'tolist') else forecasts
    }
    
    if quantile_forecasts is not None:
        result["quantile_forecasts"] = quantile_forecasts.tolist() if hasattr(quantile_forecasts, 'tolist') else quantile_forecasts
    
    if timestamps:
        result["timestamps"] = timestamps
    
    return result


def cmd_forecast(args):
    """Execute forecast command."""
    try:
        # Read input data from stdin or file
        if args.input:
            with open(args.input, 'r') as f:
                input_data = json.load(f)
        else:
            input_data = json.load(sys.stdin)
        
        # Get configuration
        model_name = input_data.get('model', 'google/timesfm-2.5-200m-pytorch')
        horizon = input_data.get('horizon', args.horizon)
        context_length = input_data.get('context_length', args.context_length)
        
        # Load the model
        if '2.5' in model_name and 'pytorch' in model_name:
            model = timesfm.TimesFM_2p5_200M_torch.from_pretrained(model_name)
        elif '2.0' in model_name or '1.0' in model_name:
            # For older models, use appropriate loader
            import timesfm as tfm
            model = tfm.TimesFm(
                context_len=context_length,
                horizon_len=horizon,
                input_patch_len=32,
                output_patch_len=128,
                num_layers=20,
                model_dims=1280,
                backend='gpu' if args.gpu else 'cpu',
            )
            model.load_from_checkpoint(repo_id=model_name)
        else:
            raise ValueError(f"Unsupported model: {model_name}")
        
        # Parse inputs
        inputs = input_data.get('inputs', [])
        if not inputs:
            raise ValueError("No input time series provided")
        
        # Convert to numpy arrays
        time_series = [load_timeseries(ts) for ts in inputs]
        
        # Configure model
        config = timesfm.ForecastConfig(
            max_context=context_length,
            max_horizon=horizon,
            normalize_inputs=input_data.get('normalize', True),
            use_continuous_quantile_head=input_data.get('quantiles', False),
            force_flip_invariance=input_data.get('flip_invariance', True),
            infer_is_positive=input_data.get('infer_positive', True),
            fix_quantile_crossing=input_data.get('fix_quantile_crossing', True),
        )
        model.compile(config)
        
        # Generate forecasts
        point_forecast, quantile_forecast = model.forecast(
            horizon=horizon,
            inputs=time_series,
        )
        
        # Format and output results
        result = format_output(
            point_forecast, 
            quantile_forecast if input_data.get('quantiles') else None,
            input_data.get('timestamps')
        )
        
        print(json.dumps(result))
        
    except Exception as e:
        error_result = {"error": str(e), "error_type": type(e).__name__}
        print(json.dumps(error_result), file=sys.stderr)
        sys.exit(1)


def cmd_version(args):
    """Print version information."""
    try:
        import timesfm
        version_info = {
            "timesfm": getattr(timesfm, '__version__', 'unknown'),
            "numpy": np.__version__,
        }
        print(json.dumps(version_info))
    except Exception as e:
        print(json.dumps({"error": str(e)}), file=sys.stderr)
        sys.exit(1)


def main():
    parser = argparse.ArgumentParser(
        description="TimesFM CLI wrapper for Ruby integration",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
    # Forecast from stdin
    echo '{"inputs": [[1,2,3,4,5]], "horizon": 3}' | python timesfm_cli.py forecast
    
    # Forecast from file
    python timesfm_cli.py forecast --input data.json
    
    # Get version
    python timesfm_cli.py version
        """
    )
    
    subparsers = parser.add_subparsers(dest='command', help='Available commands')
    
    # Forecast command
    forecast_parser = subparsers.add_parser('forecast', help='Generate forecasts')
    forecast_parser.add_argument('--input', '-i', type=str, help='Input JSON file (default: stdin)')
    forecast_parser.add_argument('--horizon', type=int, default=12, help='Forecast horizon (default: 12)')
    forecast_parser.add_argument('--context-length', type=int, default=1024, help='Context length (default: 1024)')
    forecast_parser.add_argument('--gpu', action='store_true', help='Use GPU acceleration')
    
    # Version command
    subparsers.add_parser('version', help='Print version information')
    
    args = parser.parse_args()
    
    if args.command == 'forecast':
        cmd_forecast(args)
    elif args.command == 'version':
        cmd_version(args)
    else:
        parser.print_help()
        sys.exit(1)


if __name__ == '__main__':
    main()
