import Darwin
import Foundation

enum StorageLocation {
    static let step = "Move ProtonLess Steam data"

    struct Outcome: Sendable {
        let destination: URL
        let retainedSource: URL?
    }

    static func move(
        into parent: URL,
        alias: URL = SupportPaths.support,
        steamApp: URL = SupportPaths.Steam.app,
        isSteamRunning: () -> Bool = { SteamBundle.isRunning },
        isRunnerRunning: (URL) -> Bool = { RunnerInstaller.isRunning(from: $0) }
    ) throws -> Outcome {
        let fm = FileManager.default
        let parent = parent.standardizedFileURL.resolvingSymlinksInPath()
        let alias = alias.standardizedFileURL
        let destination = parent.appending(path: SupportPaths.supportDirName)
        func path(_ url: URL) -> String {
            let value = url.path(percentEncoded: false)
            return value.count > 1 && value.hasSuffix("/") ? String(value.dropLast()) : value
        }
        let aliasPath = path(alias)
        let source = alias.resolvingSymlinksInPath().standardizedFileURL
        let sourcePath = path(source)
        let targetPath = path(destination)

        guard fm.fileExists(atPath: parent.path(percentEncoded: false)) else {
            throw StepFailure(step: step, detail: "The selected folder is unavailable.")
        }
        guard sourcePath != targetPath else { return Outcome(destination: destination, retainedSource: nil) }
        guard !targetPath.hasPrefix(sourcePath + "/"), !sourcePath.hasPrefix(targetPath + "/") else {
            throw StepFailure(step: step, detail: "Choose a folder outside the current ProtonLess Steam data directory.")
        }
        var aliasInfo = stat()
        let aliasExists = lstat(aliasPath, &aliasInfo) == 0
        let wasLink = aliasExists && aliasInfo.st_mode & S_IFMT == S_IFLNK
        let returningToDefault = targetPath == aliasPath && wasLink
        if !returningToDefault {
            var destinationInfo = stat()
            guard lstat(targetPath, &destinationInfo) != 0, errno == ENOENT else {
                throw StepFailure(step: step, detail: "A file or folder already exists at \(targetPath). Choose another location.")
            }
        }

        let lock = try DeploymentContent.acquireInstallationLock(for: steamApp)
        defer { close(lock) }
        func requireIdle() throws {
            guard !isSteamRunning() else {
                throw StepFailure(step: step, detail: "Quit Steam before moving the data.")
            }
            for build in RunnerStore.clonedBuilds(in: alias.appending(path: "runners")) {
                let runner = SupportPaths.runnerRoot(forBuild: build, runners: alias.appending(path: "runners"))
                if isRunnerRunning(runner) || isRunnerRunning(runner.resolvingSymlinksInPath()) {
                    throw StepFailure(step: step, detail: "Quit games and Wine tools using \(build) before moving the data.")
                }
            }
        }
        try requireIdle()

        if aliasExists && !fm.fileExists(atPath: sourcePath) {
            throw StepFailure(step: step, detail: "The current data location is unavailable. Reconnect its drive before moving it.")
        }
        let temporary = parent.appending(path: ".notproton-copy-\(UUID().uuidString)")
        let link = alias.deletingLastPathComponent().appending(path: ".notproton-link-\(UUID().uuidString)")
        var switched = false
        defer {
            try? fm.removeItem(at: temporary)
            if !switched { try? fm.removeItem(at: link) }
        }

        if aliasExists {
            _ = try Shell.check("/usr/bin/ditto", [sourcePath, temporary.path(percentEncoded: false)])
            let result = try Shell.run("/usr/bin/rsync", [
                "-rcln", "--delete", "--out-format=%i %n", sourcePath + "/",
                temporary.path(percentEncoded: false) + "/",
            ])
            guard result.succeeded, !result.outputLost,
                  result.stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw StepFailure(step: step, detail: "The copied data could not be verified. The original remains in place. \(result.stderr)")
            }
        } else {
            try fm.createDirectory(at: temporary, withIntermediateDirectories: false)
        }
        try requireIdle()
        var swappedOriginal: URL?
        if returningToDefault {
            guard renamex_np(temporary.path(percentEncoded: false), aliasPath, UInt32(RENAME_SWAP)) == 0 else {
                throw StepFailure(step: step, detail: "Could not restore the default location: \(String(cString: strerror(errno))).")
            }
            switched = true
            swappedOriginal = temporary
        } else {
            try fm.moveItem(at: temporary, to: destination)
            do {
                try fm.createDirectory(at: alias.deletingLastPathComponent(), withIntermediateDirectories: true)
                try fm.createSymbolicLink(at: link, withDestinationURL: destination)
                let status = aliasExists
                    ? renamex_np(link.path(percentEncoded: false), aliasPath, UInt32(RENAME_SWAP))
                    : rename(link.path(percentEncoded: false), aliasPath)
                guard status == 0 else {
                    throw StepFailure(step: step, detail: "Could not switch the data location: \(String(cString: strerror(errno))).")
                }
                switched = true
                if aliasExists { swappedOriginal = link }
            } catch {
                try? fm.removeItem(at: destination)
                throw error
            }
        }

        // The atomic swap leaves the original directory or old link at a temporary path.
        // A pre-existing link may refer to data the user manages, so retain its target.
        var retained: URL? = wasLink ? source : nil
        if let swappedOriginal {
            do { try fm.removeItem(at: swappedOriginal) }
            catch { retained = swappedOriginal }
        }
        return Outcome(destination: destination, retainedSource: retained)
    }
}
