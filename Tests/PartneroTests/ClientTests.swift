import Testing
@testable import Partnero

@Suite struct ClaimRequestTests {
    @Test func postsTheClaimToTheProgramsEndpoint() async throws {
        let transport = StubTransport()

        let result = try await Client.stub(transport: transport).claim(code: " DANIEL20 ", appUserId: " user_8f2k ", codeType: .auto)

        #expect(result == ClaimResult(status: .claimed, appUserId: "user_8f2k"))

        let request = try #require(transport.requests.last)
        #expect(request.httpMethod == "POST")
        #expect(request.url?.absoluteString == "https://app.partnero.com/api/pub/v1/mobile/YB9YT4ER/claims")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        #expect(request.value(forHTTPHeaderField: "User-Agent") == "partnero-swift/\(Partnero.version)")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(transport.lastBody == [
            "app_user_id": "user_8f2k",
            "code": "DANIEL20",
            "code_type": "auto",
            "platform": "ios",
            "first_seen_at": "2026-11-17T07:20:00.000Z",
        ])
    }

    @Test func sendsTheCodeType() async throws {
        let transport = StubTransport()

        try await Client.stub(transport: transport).claim(code: "DANIEL20", appUserId: "user_8f2k", codeType: .promotionCode)

        #expect(transport.lastBody?["code_type"] == "promotion_code")
    }

    @Test func sendsTheClickIdWithTheCode() async throws {
        let transport = StubTransport()

        try await Client.stub(transport: transport).claim(code: "DANIEL20", clickId: " a1B2c3 ", appUserId: "user_8f2k", codeType: .auto)

        #expect(transport.lastBody?["code"] == "DANIEL20")
        #expect(transport.lastBody?["click_id"] == "a1B2c3")
    }

    @Test func claimsByClickIdAlone() async throws {
        let transport = StubTransport()

        try await Client.stub(transport: transport).claim(code: nil, clickId: "a1B2c3", appUserId: "user_8f2k", codeType: .auto)

        #expect(transport.lastBody == [
            "app_user_id": "user_8f2k",
            "click_id": "a1B2c3",
            "platform": "ios",
            "first_seen_at": "2026-11-17T07:20:00.000Z",
        ])
    }

    @Test func namesTheWrapperInTheUserAgent() async throws {
        let transport = StubTransport()

        try await Client.stub(transport: transport, wrapper: "partnero-flutter/0.1.0")
            .claim(code: "DANIEL20", appUserId: "user_8f2k", codeType: .auto)

        #expect(
            transport.requests.last?.value(forHTTPHeaderField: "User-Agent")
                == "partnero-swift/\(Partnero.version) partnero-flutter/0.1.0"
        )
    }

    @Test(arguments: ["", "  "])
    func reportsABlankClickIdAsTheClickId(clickId: String) async {
        let transport = StubTransport()

        await #expect(throws: PartneroError.invalidInput(field: .clickId)) {
            try await Client.stub(transport: transport).claim(code: nil, clickId: clickId, appUserId: "user_8f2k", codeType: .auto)
        }
        #expect(transport.requestCount == 0)
    }

    @Test(arguments: ["a1-b2", "a1 b2", String(repeating: "a", count: 33)])
    func rejectsAnInvalidClickIdWithoutARequest(clickId: String) async {
        let transport = StubTransport()

        await #expect(throws: PartneroError.invalidInput(field: .clickId)) {
            try await Client.stub(transport: transport).claim(code: nil, clickId: clickId, appUserId: "user_8f2k", codeType: .auto)
        }
        #expect(transport.requestCount == 0)
    }

    @Test func usesTheBaseURLOverride() async throws {
        let transport = StubTransport()
        let client = Client.stub(transport: transport, baseURL: link("https://staging.example.com/"))

        try await client.claim(code: "DANIEL20", appUserId: "user_8f2k", codeType: .auto)

        #expect(transport.requests.last?.url?.absoluteString == "https://staging.example.com/api/pub/v1/mobile/YB9YT4ER/claims")
    }

    @Test func acceptsAnEmailAsTheAppUserId() async throws {
        let transport = StubTransport()

        try await Client.stub(transport: transport).claim(code: "DANIEL20", appUserId: "jane@example.com", codeType: .auto)

        #expect(transport.lastBody?["app_user_id"] == "jane@example.com")
    }

    @Test(arguments: [
        ("", "user_8f2k", PartneroError.Field.code),
        ("   ", "user_8f2k", PartneroError.Field.code),
        ("DANIEL 20", "user_8f2k", PartneroError.Field.code),
        (String(repeating: "A", count: 101), "user_8f2k", PartneroError.Field.code),
        ("DANIEL20", "", PartneroError.Field.appUserId),
        ("DANIEL20", "$RCAnonymousID:8c1f2b", PartneroError.Field.appUserId),
        ("DANIEL20", "user name", PartneroError.Field.appUserId),
        ("DANIEL20", String(repeating: "a", count: 256), PartneroError.Field.appUserId),
    ])
    func rejectsInvalidInputWithoutARequest(code: String, appUserId: String, field: PartneroError.Field) async {
        let transport = StubTransport()

        await #expect(throws: PartneroError.invalidInput(field: field)) {
            try await Client.stub(transport: transport).claim(code: code, appUserId: appUserId, codeType: .auto)
        }
        #expect(transport.requestCount == 0)
    }

    @Test func rejectsABlankPublicId() async {
        let transport = StubTransport()

        await #expect(throws: PartneroError.invalidInput(field: .programId)) {
            try await Client.stub(transport: transport, programId: "  ").claim(code: "DANIEL20", appUserId: "user_8f2k", codeType: .auto)
        }
        #expect(transport.requestCount == 0)
    }
}

@Suite struct ClaimResponseTests {
    @Test func reportsAnAlreadyClaimedUser() async throws {
        let result = try await Client.stub(transport: StubTransport(body: StubTransport.alreadyClaimed))
            .claim(code: "DANIEL20", appUserId: "user_8f2k", codeType: .auto)

        #expect(result.status == .alreadyClaimed)
    }

    @Test(arguments: [
        (400, #"{"status":0,"message":"The code format is invalid.","errors":{"code":["The code format is invalid."]}}"#, PartneroError.invalidInput(field: .code)),
        (400, #"{"status":0,"message":"Invalid","errors":{"app_user_id":["Invalid"]}}"#, PartneroError.invalidInput(field: .appUserId)),
        (400, #"{"status":0,"message":"Invalid"}"#, PartneroError.invalidInput(field: .request)),
        (404, #"{"status":0,"message":"Code not found"}"#, PartneroError.codeNotFound),
        (409, #"{"status":0,"message":"The code matches more than one partner"}"#, PartneroError.codeConflict(message: "The code matches more than one partner")),
        (429, #"{"message":"Too Many Attempts."}"#, PartneroError.rateLimited),
        (500, #"{"status":0,"message":"Failed to claim code"}"#, PartneroError.server(status: 500, message: "Failed to claim code")),
        (502, "<html>Bad gateway</html>", PartneroError.server(status: 502, message: nil)),
        (200, #"{"status":1}"#, PartneroError.server(status: 200, message: "Unexpected response from Partnero.")),
    ])
    func mapsErrorResponses(status: Int, body: String, error: PartneroError) async {
        await #expect(throws: error) {
            try await Client.stub(transport: StubTransport(status: status, body: body))
                .claim(code: "DANIEL20", appUserId: "user_8f2k", codeType: .auto)
        }
    }

    @Test func reportsTransportFailuresAsNetworkErrors() async {
        await #expect {
            try await Client.stub(transport: StubTransport(error: offline))
                .claim(code: "DANIEL20", appUserId: "user_8f2k", codeType: .auto)
        } throws: { error in
            if case .network = error as? PartneroError { return true }
            return false
        }
    }

    @Test func reportsCancellationAsCancellation() async {
        await #expect(throws: CancellationError.self) {
            try await Client.stub(transport: StubTransport(error: cancelled))
                .claim(code: "DANIEL20", appUserId: "user_8f2k", codeType: .auto)
        }
    }
}

@Suite struct FirstSeenTests {
    @Test func isRecordedOnceAndNeverOverwritten() {
        let storage = MemoryStorage()

        _ = Client.stub(storage: storage, clock: clock(1_794_900_000))
        _ = Client.stub(storage: storage, clock: clock(1_800_000_000))

        #expect(storage.string(forKey: Client.firstSeenAtKey) == "2026-11-17T07:20:00.000Z")
    }
}

@Suite struct DeepLinkTests {
    @Test(arguments: [
        ("https://example.com/?ref=DANIEL20", "DANIEL20"),
        ("https://example.com/pricing?utm_source=x&REF=DANIEL20", "DANIEL20"),
        ("myapp://claim?ref=%20DANIEL20%20", "DANIEL20"),
    ])
    func readsTheCode(string: String, code: String) throws {
        #expect(try Client.stub().code(from: link(string)) == code)
    }

    @Test(arguments: ["https://example.com/", "https://example.com/?ref=", "https://example.com/?aff=DANIEL20"])
    func returnsNilWithoutACode(string: String) throws {
        #expect(try Client.stub().code(from: link(string)) == nil)
    }

    @Test func usesTheProgramsReferralParameter() throws {
        let client = Client.stub(referralParameter: "aff")

        #expect(try client.code(from: link("https://example.com/?aff=DANIEL20&ref=OTHER")) == "DANIEL20")
    }

    @Test func claimsTheCodeInALink() async throws {
        let transport = StubTransport()

        let result = try await Client.stub(transport: transport).claim(url: link("https://example.com/?ref=DANIEL20"), appUserId: "user_8f2k")

        #expect(result?.status == .claimed)
        #expect(transport.lastBody?["code"] == "DANIEL20")
    }

    @Test func readsAPartneroAppLink() throws {
        let url = link("myapp://claim?partnero_code=DANIEL20&partnero_click=a1B2c3&ref=OTHER")

        #expect(try Client.stub().code(from: url) == "DANIEL20")
        #expect(Client.stub().clickId(from: url) == "a1B2c3")
    }

    @Test func claimsAnAppLinkWithItsClick() async throws {
        let transport = StubTransport()

        try await Client.stub(transport: transport)
            .claim(url: link("myapp://claim?partnero_code=DANIEL20&partnero_click=a1B2c3"), appUserId: "user_8f2k")

        #expect(transport.lastBody?["code"] == "DANIEL20")
        #expect(transport.lastBody?["click_id"] == "a1B2c3")
    }

    @Test func claimsALinkWithOnlyAClick() async throws {
        let transport = StubTransport()

        try await Client.stub(transport: transport).claim(url: link("myapp://claim?partnero_click=a1B2c3"), appUserId: "user_8f2k")

        #expect(transport.lastBody?["click_id"] == "a1B2c3")
        #expect(transport.lastBody?["code"] == nil)
    }

    @Test func ignoresAMalformedClickInALink() async throws {
        let transport = StubTransport()

        try await Client.stub(transport: transport)
            .claim(url: link("https://example.com/?ref=DANIEL20&partnero_click=not-valid"), appUserId: "user_8f2k")

        #expect(transport.lastBody?["code"] == "DANIEL20")
        #expect(transport.lastBody?["click_id"] == nil)
    }

    @Test func defaultsToTheAffiliateReferralParameter() {
        #expect(Configuration(programId: "YB9YT4ER").referralParameter == "aff")
    }

    @Test func doesNotCallPartneroForALinkWithoutACode() async throws {
        let transport = StubTransport()

        let result = try await Client.stub(transport: transport).claim(url: link("https://example.com/"), appUserId: "user_8f2k")

        #expect(result == nil)
        #expect(transport.requestCount == 0)
    }
}

@Suite struct PublicAPITests {
    @Test func wordsErrorsLikeTheAndroidSDK() {
        #expect(PartneroError.notConfigured.localizedDescription == "Partnero.configure must be called before claiming a code.")
        #expect(PartneroError.invalidInput(field: .appUserId).localizedDescription == "The app user ID is blank or not valid.")
        #expect(PartneroError.invalidInput(field: .code).localizedDescription == "The referral code is blank or not valid.")
    }

    @Test func buildsRevenueCatAttributes() {
        #expect(Partnero.revenueCatAttributes(code: " DANIEL20 ") == ["partnero_code": "DANIEL20"])
        #expect(Partnero.revenueCatAttributes(code: "  ").isEmpty)
    }
}
