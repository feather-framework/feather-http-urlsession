import FeatherHTTP
import HTTPTypes
import OpenAPIRuntime

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// URLSession-backed HTTP executor for real network requests.
public struct URLSessionHTTPExecutor: HTTPExecutor {

    public enum Error: Swift.Error {
        case missingURL(path: String?)
        case invalidHTTPResponse
    }

    public let session: URLSession
    public let baseURL: URL?
    public let maxBodyBytes: Int
    public var responseMaxBodyBytes: Int { maxBodyBytes }

    /// Creates a URLSession-backed HTTP executor.
    ///
    /// - Parameters:
    ///   - session: The URL session used to execute requests.
    ///   - baseURL: The optional base URL used for relative request paths.
    ///   - maxBodyBytes: Maximum collected body size for request and response buffering.
    public init(
        session: URLSession = .shared,
        baseURL: URL? = nil,
        maxBodyBytes: Int = 16 * 1024 * 1024
    ) {
        self.session = session
        self.baseURL = baseURL
        self.maxBodyBytes = maxBodyBytes
    }

    /// Executes one request using `URLSession`.
    ///
    /// - Parameters:
    ///   - req: The HTTP request metadata.
    ///   - body: The outgoing request body stream.
    /// - Returns: A tuple containing the response head and response body.
    /// - Throws: An error if URL resolution, body collection, transport, or response conversion fails.
    public func execute(
        req: HTTPRequest,
        body: HTTPBody
    ) async throws -> (response: HTTPResponse, body: HTTPBody) {
        try await execute(req: req, body: body, options: .init())
    }

    public func execute(
        req: HTTPRequest,
        body: HTTPBody,
        options: RequestOptions
    ) async throws -> (response: HTTPResponse, body: HTTPBody) {
        let resolvedURL = try resolveURL(from: req)

        var urlRequest = URLRequest(url: resolvedURL)
        urlRequest.httpMethod = req.method.rawValue
        if let timeout = options.timeout {
            urlRequest.timeoutInterval =
                TimeInterval(timeout.components.seconds)
                + (TimeInterval(timeout.components.attoseconds)
                    / 1_000_000_000_000_000_000)
        }

        for field in req.headerFields {
            urlRequest.addValue(
                field.value,
                forHTTPHeaderField: field.name.rawName
            )
        }

        let bodyData = try await Data(collecting: body, upTo: maxBodyBytes)
        if !bodyData.isEmpty {
            urlRequest.httpBody = bodyData
        }

        let (data, urlResponse) = try await session.data(for: urlRequest)
        guard let httpURLResponse = urlResponse as? HTTPURLResponse else {
            throw Error.invalidHTTPResponse
        }

        var headerFields = HTTPFields()
        for (key, value) in httpURLResponse.allHeaderFields {
            guard let key = key as? String,
                let value = value as? String,
                let name = HTTPField.Name(key)
            else {
                continue
            }
            headerFields.append(.init(name: name, value: value))
        }

        let response = HTTPResponse(
            status: .init(code: httpURLResponse.statusCode),
            headerFields: headerFields
        )

        return (
            response: response,
            body: HTTPBody(data)
        )
    }

    private func resolveURL(from request: HTTPRequest) throws -> URL {
        if let path = request.path,
            let absolute = URL(string: path),
            absolute.scheme != nil
        {
            return absolute
        }

        if let scheme = request.scheme,
            let authority = request.authority,
            let requestBaseURL = URL(string: "\(scheme)://\(authority)")
        {
            return resolveRelativeURL(
                from: request.path,
                baseURL: requestBaseURL
            )
        }

        if let baseURL {
            return resolveRelativeURL(from: request.path, baseURL: baseURL)
        }

        throw Error.missingURL(path: request.path)
    }

    private func resolveRelativeURL(
        from rawPath: String?,
        baseURL: URL
    ) -> URL {
        guard let rawPath, !rawPath.isEmpty else {
            return baseURL
        }
        if let resolved = URL(string: rawPath, relativeTo: baseURL)?.absoluteURL
        {
            return resolved
        }
        return baseURL
    }
}
