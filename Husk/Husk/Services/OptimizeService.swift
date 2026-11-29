//
//  OptimizeService.swift
//  Husk
//

import Foundation

enum OptimizeService {
    static let tasks: [OptimizeTask] = [
        OptimizeTask(
            id: "quicklook",
            title: "Rebuild Quick Look cache",
            detail: "Resets generated file previews with qlmanage -r cache. Use this when previews are stale.",
            systemImage: "eye",
            needsAdmin: false,
            confirmTitle: "Reset Quick Look cache?",
            confirmMessage: "Generated file previews will be rebuilt as you browse. This runs qlmanage -r cache.",
            actionLabel: "Reset cache"
        ),
        OptimizeTask(
            id: "launchservices",
            title: "Rebuild Launch Services database",
            detail: "Fixes duplicate \"Open With\" entries and stale app/file associations for your user account.",
            systemImage: "square.grid.2x2",
            needsAdmin: false,
            confirmTitle: "Rebuild Launch Services database?",
            confirmMessage: "macOS will re-index app associations for your user domain. First-launch prompts for some apps may reappear once.",
            actionLabel: "Rebuild database"
        ),
        OptimizeTask(
            id: "fontcache",
            title: "Clear user font cache",
            detail: "Resets user font databases with atsutil databases -removeUser. Useful when apps render garbled or missing fonts.",
            systemImage: "textformat",
            needsAdmin: false,
            confirmTitle: "Clear user font cache?",
            confirmMessage: "macOS will regenerate your user font cache automatically. Running apps may need a restart to pick up changes.",
            actionLabel: "Clear font cache"
        )
    ]

    static func run(_ task: OptimizeTask) async -> (success: Bool, message: String) {
        switch task.id {
        case "quicklook":
            return await runProcess("/usr/bin/qlmanage", args: ["-r", "cache"])
        case "launchservices":
            return await runProcess(
                "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister",
                args: ["-kill", "-r", "-domain", "local", "-domain", "user"],
                timeout: 30
            )
        case "fontcache":
            return await runProcess("/usr/bin/atsutil", args: ["databases", "-removeUser"], timeout: 15)
        default:
            return (false, "Unknown task")
        }
    }

    private static func runProcess(_ launchPath: String, args: [String], timeout: TimeInterval = 10) async -> (Bool, String) {
        do {
            let result = try await ProcessRunner.run(launchPath, arguments: args, timeout: timeout)
            if result.timedOut { return (false, "Command timed out and was stopped.") }
            if result.truncated { return (false, "Command exceeded the output limit and was stopped.") }
            let text = (result.text + String(decoding: result.errorOutput, as: UTF8.self))
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return (result.exitCode == 0, text.isEmpty ? (result.exitCode == 0 ? "Completed successfully." : "Exit code \(result.exitCode)") : text)
        } catch { return (false, error.localizedDescription) }
    }
}
