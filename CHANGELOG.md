# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](http://keepachangelog.com/)
and this project adheres to [Semantic Versioning](http://semver.org/).

## [1.2.1] - Unreleased

## [1.2.0] - 2026-12-31

### Changed

- Speed up super_delegate by avoiding delegation of its internal helpers. (2670b63)

### Removed

- Internal SuperDelegate helper methods for finding the calling method and next delegate. (2670b63)

### Fixed

- Pass keyword arguments to methods delegated with delegate_missing_methods :class. (2670b63)
