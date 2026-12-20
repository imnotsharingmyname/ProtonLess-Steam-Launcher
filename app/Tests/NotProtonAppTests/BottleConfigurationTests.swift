import Foundation
import Testing

@testable import NotProtonApp

@Suite("CrossOver bottle settings")
struct BottleConfigurationTests {
    @Test("Environment variables are read only from the bottle environment section")
    func readsEnvironment() throws {
        let dir = try scratchDirectory("bottle-environment")
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appending(path: "cxbottle.conf")
        try Data("""
        [Bottle]
        "WineArch" = "arm64"

        [EnvironmentVariables]
        "D3DM_MTL4" = "1"
        "CX_X86_EMULATOR" = "crossarch"
        ;; "IGNORED" = "1"

        [Other]
        "NOT_AN_ENVIRONMENT" = "1"
        """.utf8).write(to: file)

        let environment = BottleConfiguration.environment(at: file)
        #expect(environment["D3DM_MTL4"] == "1")
        #expect(environment["CX_X86_EMULATOR"] == "crossarch")
        #expect(environment["WineArch"] == nil)
        #expect(environment["NOT_AN_ENVIRONMENT"] == nil)
        #expect(BottleConfiguration.emulation(at: file) == .crossArchitecture)
    }

    @Test("The emulation setting changes without dropping other bottle environment values")
    func writesEmulation() throws {
        let dir = try scratchDirectory("bottle-emulation")
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appending(path: "cxbottle.conf")
        try Data("""
        [EnvironmentVariables]
        "D3DM_MTL4" = "1"
        "CX_X86_EMULATOR" = "fex"
        """.utf8).write(to: file)

        try BottleConfiguration.setEmulation(.crossArchitecture, at: file)
        #expect(BottleConfiguration.emulation(at: file) == .crossArchitecture)
        #expect(BottleConfiguration.environment(at: file)["D3DM_MTL4"] == "1")
    }
}
