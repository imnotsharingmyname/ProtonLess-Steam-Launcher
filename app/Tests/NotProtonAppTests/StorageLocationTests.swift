import Foundation
import Testing
@testable import NotProtonApp

@Suite("Custom storage location")
struct StorageLocationTests {
    private func fixture() throws -> (URL, URL, URL, URL) {
        let root = try scratchDirectory("custom-storage")
        let support = root.appending(path: "support/notproton")
        let destination = root.appending(path: "external")
        let apps = root.appending(path: "Applications")
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: apps, withIntermediateDirectories: true)
        try Data("bridge-data".utf8).write(to: support.appending(path: "file"))
        try FileManager.default.createSymbolicLink(atPath: support.appending(path: "link").path,
                                                   withDestinationPath: "file")
        return (root, support, destination, apps.appending(path: "Steam.app"))
    }

    @Test("Moves checked data and keeps existing paths working")
    func movesData() throws {
        let (root, alias, parent, steam) = try fixture()
        defer { try? FileManager.default.removeItem(at: root) }
        let result = try StorageLocation.move(into: parent, alias: alias, steamApp: steam,
                                              isSteamRunning: { false }, isRunnerRunning: { _ in false })
        #expect(result.destination.path == parent.appending(path: "notproton").path)
        #expect(try String(contentsOf: alias.appending(path: "link"), encoding: .utf8) == "bridge-data")
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: alias.path) == result.destination.path)
        #expect(result.retainedSource == nil)
    }

    @Test("A running Steam refuses migration and preserves the original")
    func refusesActiveSteam() throws {
        let (root, alias, parent, steam) = try fixture()
        defer { try? FileManager.default.removeItem(at: root) }
        #expect(throws: StepFailure.self) {
            try StorageLocation.move(into: parent, alias: alias, steamApp: steam,
                                     isSteamRunning: { true }, isRunnerRunning: { _ in false })
        }
        #expect(try String(contentsOf: alias.appending(path: "file"), encoding: .utf8) == "bridge-data")
        #expect(!FileManager.default.fileExists(atPath: parent.appending(path: "notproton").path))
    }

    @Test("A running Wine runner blocks migration")
    func refusesActiveRunner() throws {
        let (root, alias, parent, steam) = try fixture()
        defer { try? FileManager.default.removeItem(at: root) }
        let runner = alias.appending(path: "runners/crossover-fixture")
        try FileManager.default.createDirectory(at: runner, withIntermediateDirectories: true)
        #expect(throws: StepFailure.self) {
            try StorageLocation.move(into: parent, alias: alias, steamApp: steam,
                                     isSteamRunning: { false }, isRunnerRunning: { $0.path.contains("crossover-fixture") })
        }
        #expect(try String(contentsOf: alias.appending(path: "file"), encoding: .utf8) == "bridge-data")
        #expect(!FileManager.default.fileExists(atPath: parent.appending(path: "notproton").path))
    }

    @Test("An existing target is never replaced")
    func refusesOccupiedTarget() throws {
        let (root, alias, parent, steam) = try fixture()
        defer { try? FileManager.default.removeItem(at: root) }
        let occupied = parent.appending(path: "notproton")
        try FileManager.default.createDirectory(at: occupied, withIntermediateDirectories: true)
        #expect(throws: StepFailure.self) {
            try StorageLocation.move(into: parent, alias: alias, steamApp: steam,
                                     isSteamRunning: { false }, isRunnerRunning: { _ in false })
        }
        #expect(try String(contentsOf: alias.appending(path: "file"), encoding: .utf8) == "bridge-data")
        #expect(FileManager.default.fileExists(atPath: occupied.path))
    }

    @Test("Returning to the default path retains the old custom copy")
    func returnsToDefault() throws {
        let (root, alias, parent, steam) = try fixture()
        defer { try? FileManager.default.removeItem(at: root) }
        let moved = try StorageLocation.move(into: parent, alias: alias, steamApp: steam,
                                             isSteamRunning: { false }, isRunnerRunning: { _ in false })
        let restored = try StorageLocation.move(into: alias.deletingLastPathComponent(), alias: alias, steamApp: steam,
                                                isSteamRunning: { false }, isRunnerRunning: { _ in false })
        #expect(restored.destination.path == alias.path)
        #expect(restored.retainedSource?.path == moved.destination.path)
        #expect(try String(contentsOf: alias.appending(path: "link"), encoding: .utf8) == "bridge-data")
        #expect(try String(contentsOf: moved.destination.appending(path: "file"), encoding: .utf8) == "bridge-data")
        #expect(throws: (any Error).self) { try FileManager.default.destinationOfSymbolicLink(atPath: alias.path) }
    }

    @Test("An unavailable linked volume is not replaced")
    func refusesUnavailableSource() throws {
        let (root, alias, parent, steam) = try fixture()
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.removeItem(at: alias)
        try FileManager.default.createSymbolicLink(at: alias, withDestinationURL: root.appending(path: "missing"))
        #expect(throws: StepFailure.self) {
            try StorageLocation.move(into: parent, alias: alias, steamApp: steam,
                                     isSteamRunning: { false }, isRunnerRunning: { _ in false })
        }
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: alias.path).hasSuffix("/missing"))
    }

    @Test("Moves data to an external volume when one is supplied")
    func movesAcrossVolumes() throws {
        guard let path = ProcessInfo.processInfo.environment["NOTPROTON_TEST_STORAGE_PARENT"] else { return }
        let (root, alias, _, steam) = try fixture()
        let external = URL(filePath: path).appending(path: ".notproton-storage-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: external, withIntermediateDirectories: false)
        defer {
            try? FileManager.default.removeItem(at: root)
            try? FileManager.default.removeItem(at: external)
        }
        let result = try StorageLocation.move(into: external, alias: alias, steamApp: steam,
                                              isSteamRunning: { false }, isRunnerRunning: { _ in false })
        #expect(try String(contentsOf: alias.appending(path: "link"), encoding: .utf8) == "bridge-data")
        #expect(result.destination.deletingLastPathComponent().path == external.path)
    }
}
