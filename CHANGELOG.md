# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](http://keepachangelog.com/)
and this project adheres to [Semantic Versioning](http://semver.org/).

## [1.1.1] - Unreleased

## [1.1.0] - 2026-12-26

### Added

- Test against Ruby 4.0. (fe9826a)
- Test against Ruby 4.1. (fa3198b)

### Changed

- Reorganize Client class methods and apply latest standard style. (fe9826a)
- Use SimpleCov skip in place of the deprecated add_filter. (fa3198b)
- Speed up super_delegate, delegated calls, and respond_to? checks. (01c539e)

### Removed

- Testing for Ruby 3.2. (fe9826a)
- Unused codeclimate-test-reporter development dependency. (fa3198b)
- Internal SuperDelegate matcher methods for library, gem home, and debugging paths. (01c539e)

### Fixed

- Remove stored delegates when an object is uncast instead of leaking them. (01c539e)
- Allow super_delegate to work when GEM_HOME is not set. (01c539e)
- Make the activation and roles_over_objects examples runnable. (b2077c5)
