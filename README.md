# Feather HTTP - URLSession Executor

URLSession-based implementation for the Feather HTTP API package.

[
    ![Release: 1.0.0-beta.1](https://img.shields.io/badge/Release-1.0.0--beta.1-F05138)
](https://github.com/feather-framework/feather-http-urlsession/releases/tag/1.0.0-beta.1)

## Features

- URLSession transport for the Feather HTTP executor API
- Designed for modern Swift concurrency
- Supports absolute URLs, request scheme and authority, or a configured base URL
- Supports per-request options, including URLSession timeout forwarding
- Response helpers from Feather HTTP for status, headers, text, JSON, and streaming bodies
- Unit tests with code coverage support

## Requirements

![Swift 6.1+](https://img.shields.io/badge/Swift-6%2E1%2B-F05138)
![Platforms: Linux, macOS, iOS, tvOS, watchOS, visionOS](https://img.shields.io/badge/Platforms-Linux_%7C_macOS_%7C_iOS_%7C_tvOS_%7C_watchOS_%7C_visionOS-F05138)

- Swift 6.1+
- Platforms:
  - Linux
  - macOS 15+
  - iOS 18+
  - tvOS 18+
  - watchOS 11+
  - visionOS 2+

## Installation

Use Swift Package Manager; add the dependency to your `Package.swift` file:

```swift
.package(url: "https://github.com/feather-framework/feather-http-urlsession", exact: "1.0.0-beta.1"),
```

Then add `FeatherHTTPURLSession` to your target dependencies:

```swift
.product(name: "FeatherHTTPURLSession", package: "feather-http-urlsession"),
```

## Usage

[
    ![DocC API documentation](https://img.shields.io/badge/DocC-API_documentation-F05138)
](https://feather-framework.github.io/feather-http/)

API documentation is available at the following link.

```swift
import FeatherHTTP
import FeatherHTTPURLSession

let executor = URLSessionHTTPExecutor(
    baseURL: URL(string: "https://api.example.com")
)

try await executor.withOperation(
    options: .init(timeout: .seconds(2)),
    request: Request(method: .get, path: "/todos")
) { response in
    let text = try await response.plainTextBody()
    print(text)
}
```

> [!WARNING]
> This repository is a work in progress, things can break until it reaches v1.0.0.

## Executor implementations

The following Swift executor implementations are available:

- [Async HTTP Client](https://github.com/feather-framework/feather-http-ahc)
- [Vapor Testing](https://github.com/feather-framework/feather-http-vapor-testing)
- [Hummingbird Testing](https://github.com/feather-framework/feather-http-hummingbird-testing)

## Development

- Build: `swift build`
- Test:
  - local: `make test`
  - using Docker: `make docker-test`
- Format: `make format`
- Check: `make check`

## Contributing

[Pull requests](https://github.com/feather-framework/feather-http-urlsession/pulls) are welcome. Please keep changes focused and include tests for new logic.
