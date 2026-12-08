#!/bin/sh
#
# Build-time guard against the FrankenPHP version floor that Octane enforces.
#
# octane:frankenphp aborts when the bundled FrankenPHP is below the floor
# declared in vendor/laravel/octane/src/Commands/Concerns/InstallsFrankenPhpDependencies.php.
# Before aborting it tries to replace the binary unattended. As www-data against
# a root-owned /usr/local/bin that throws Permission denied, the web container
# crash-loops, and Caddy answers every request with its own plain-text 404.
# No PHP test catches this. Build time does.
#
set -eu

octane_floor_file="vendor/laravel/octane/src/Commands/Concerns/InstallsFrankenPhpDependencies.php"

if [ ! -f "$octane_floor_file" ]; then
    echo "ERROR: $octane_floor_file not found. Did laravel/octane move it?" >&2
    exit 1
fi

binary_version="$(frankenphp --version | head -n1 | sed -n 's/^[^0-9]*\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\).*/\1/p')"
required_version="$(sed -n "s/.*requiredFrankenPhpVersion *= *'\([0-9][0-9.]*\)'.*/\1/p" "$octane_floor_file" | head -n1)"

if [ -z "$binary_version" ] || [ -z "$required_version" ]; then
    echo "ERROR: could not resolve versions (frankenphp='$binary_version', octane floor='$required_version')" >&2
    exit 1
fi

echo "FrankenPHP binary:  $binary_version"
echo "Octane requires:    $required_version"

# BusyBox sort has no -V; compare with PHP instead.
if ! php -r 'exit(version_compare($argv[1], $argv[2], ">=") ? 0 : 1);' "$binary_version" "$required_version"; then
    echo "ERROR: FrankenPHP $binary_version is below Octane's floor ($required_version)." >&2
    echo "Fix one side: bump the runtime image, or hold laravel/octane below the release that raised the floor." >&2
    exit 1
fi

echo "OK: FrankenPHP $binary_version satisfies Octane's floor."
