import FeatherHTTP
import FeatherHTTPURLSession
import Foundation
import HTTPTypes
import OpenAPIRuntime
import Testing

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

@Suite(.serialized)
struct URLSessionHTTPExecutorTests {

    enum MockError: Error {
        case badURL
        case badServerResponse
    }

    final class MockURLProtocol: URLProtocol {
        nonisolated(unsafe) static var handler:
            ((URLRequest) throws -> (HTTPURLResponse, Data))?

        override class func canInit(with request: URLRequest) -> Bool {
            true
        }

        override class func canonicalRequest(for request: URLRequest)
            -> URLRequest
        {
            request
        }

        override func startLoading() {
            guard let handler = Self.handler else {
                client?
                    .urlProtocol(
                        self,
                        didFailWithError: MockError.badServerResponse
                    )
                return
            }

            do {
                let (response, data) = try handler(request)
                client?
                    .urlProtocol(
                        self,
                        didReceive: response,
                        cacheStoragePolicy: .notAllowed
                    )
                client?.urlProtocol(self, didLoad: data)
                client?.urlProtocolDidFinishLoading(self)
            }
            catch {
                client?.urlProtocol(self, didFailWithError: error)
            }
        }

        override func stopLoading() {}
    }

    @Test
    func executesRequestWithBaseURL() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        let session = URLSession(configuration: config)

        MockURLProtocol.handler = { request in
            #expect(request.httpMethod == "GET")
            #expect(
                request.url?.absoluteString
                    == "https://example.com/search?q=asf"
            )
            #expect(
                request.value(forHTTPHeaderField: "Authorization")
                    == "Bearer initial-token"
            )
            #expect(request.timeoutInterval == 2)

            guard let url = request.url else {
                throw MockError.badURL
            }
            guard
                let response = HTTPURLResponse(
                    url: url,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: [
                        "asdf": "asfd",
                        "Set-Cookie": "session=xyz; Path=/",
                    ]
                )
            else {
                throw MockError.badServerResponse
            }
            return (response, Data("foo".utf8))
        }

        defer {
            MockURLProtocol.handler = nil
        }

        let token = "initial-token"

        let executor = URLSessionHTTPExecutor(
            session: session,
            baseURL: URL(string: "https://example.com/api")
        )
        _ = try await executor.withOperation(
            options: .init(timeout: .seconds(2)),
            request: Request(
                method: .get,
                path: "/search?q=asf",
                headerFields: [.authorization: "Bearer \(token)"]
            )
        ) { response in
            #expect(response.status == .ok)
            #expect(response.headerValue(.init("asdf")!) == "asfd")
            let text = try await response.plainTextBody()
            #expect(text == "foo")
        }
    }

    @Test
    func missingBaseURLThrows() async throws {
        let executor = URLSessionHTTPExecutor(
            session: URLSession(configuration: .ephemeral),
            baseURL: nil
        )

        await #expect(throws: URLSessionHTTPExecutor.Error.self) {
            try await executor.withOperation(
                request: Request(method: .get, path: "/relative")
            ) { response in
                #expect(response.status == .ok)
            }
        }
    }

    @Test
    func schemeAndAuthorityBuildURL() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        let session = URLSession(configuration: config)

        MockURLProtocol.handler = { request in
            #expect(
                request.url?.absoluteString
                    == "https://example.com/from-components?q=1"
            )

            guard let url = request.url else {
                throw MockError.badURL
            }
            guard
                let response = HTTPURLResponse(
                    url: url,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: nil
                )
            else {
                throw MockError.badServerResponse
            }
            return (response, Data())
        }

        defer {
            MockURLProtocol.handler = nil
        }

        let executor = URLSessionHTTPExecutor(session: session, baseURL: nil)
        try await executor.withOperation(
            request: Request(
                method: .get,
                scheme: "https",
                authority: "example.com",
                path: "/from-components?q=1"
            )
        ) { response in
            #expect(response.status == .ok)
        }
    }
}
