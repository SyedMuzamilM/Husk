import Foundation
import Testing
@testable import HuskCore

struct SafetyTests {
    @Test func sensitiveParentsAreProtected() {
        #expect(PathSafety.isProtected(NSHomeDirectory() + "/Library"))
        #expect(PathSafety.isProtected("/Users"))
        #expect(PathSafety.isProtected(NSHomeDirectory() + "/.Trash"))
    }

    @Test func symlinkedAncestorCannotBypassProtection() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let alias = root.appendingPathComponent("alias")
        try FileManager.default.createSymbolicLink(at: alias, withDestinationURL: URL(fileURLWithPath: "/System"))
        #expect(PathSafety.isProtected(alias.appendingPathComponent("Library").path))
    }

    @Test func unknownCachesRequireReview() {
        let classification = PathSafety.classifyCachePath(NSHomeDirectory() + "/Library/Caches/unknown-app")
        #expect(classification.0 != .safe)
    }

    @Test func historiesAndInstalledToolsAreNotBulkSafeTargets() throws {
        let fixture = try Fixture(); defer { fixture.clean() }
        let targets = CleanScanner.buildTargets(home: fixture.root.path)
        for target in targets where target.path.hasSuffix("/dev_data") || target.path.hasSuffix("/.gemini/tmp") {
            #expect(target.safetyOverride != .safe)
        }
    }

    @Test func targetDedupKeepsSpecificLeavesAndSimilarNamedSiblings() throws {
        let fixture = try Fixture(); defer { fixture.clean() }
        func target(_ suffix: String, safety: SafetyLabel? = nil) -> CleanTarget {
            CleanTarget(categoryID: "fixture", categoryName: "Fixture", systemImage: "folder", name: suffix,
                        path: fixture.root.appendingPathComponent(suffix).path, safetyOverride: safety, reasonOverride: nil)
        }
        let result = CleanScanner.uniqueTargets([target("a"), target("a-b"), target("a/child"),
                                                 target("a/child"), target("a/child", safety: .caution)])
        #expect(result.count == 2)
        #expect(result.contains { $0.path.hasSuffix("/a-b") })
        #expect(result.first { $0.path.hasSuffix("/a/child") }?.safetyOverride == .caution)
    }

    @Test func cleanupDiscoveryIsBoundedAndReportsPartialCoverage() throws {
        let fixture = try Fixture(); defer { fixture.clean() }
        let caches = fixture.root.appendingPathComponent("Library/Caches")
        try FileManager.default.createDirectory(at: caches, withIntermediateDirectories: true)
        for index in 0..<20 { _ = FileManager.default.createFile(atPath: caches.appendingPathComponent("cache-\(index)").path, contents: nil) }
        let result = try CleanScanner.discoverTargets(home: fixture.root.path, maxEntries: 5)
        #expect(result.targets.filter { $0.categoryID == "user-caches" }.count == 5)
        #expect(result.issues.contains { $0.message.contains("limit reached") })
        #expect(throws: CancellationError.self) {
            try CleanScanner.discoverTargets(home: fixture.root.path, shouldCancel: { true })
        }
    }

    @Test func treemapIdentityIsStable() {
        let node = DiskNode(name: "same", path: "/tmp/same", isDirectory: false, byteCount: 10)
        let bounds = CGRect(x: 0, y: 0, width: 100, height: 100)
        #expect(TreemapLayout.squarify(nodes: [node], rect: bounds).first?.id ==
                TreemapLayout.squarify(nodes: [node], rect: bounds).first?.id)
    }

    @Test func ownerBundleIDOnlyMatchesLibraryLocations() {
        let home = NSHomeDirectory()
        #expect(CleanScanner.ownerBundleID(for: home + "/Code/my-app/.next") == nil)
        #expect(CleanScanner.ownerBundleID(for: home + "/Projects/Claude/notes") == nil)
        #expect(CleanScanner.ownerBundleID(for: home + "/Library/Application Support/Code/Cache") == "com.microsoft.VSCode")
        #expect(CleanScanner.ownerBundleID(for: home + "/Library/Caches/Google/Chrome") == "com.google.Chrome")
    }

    @Test func zigProjectCacheRequiresBuildZigManifest() throws {
        let fixture = try Fixture(); defer { fixture.clean() }
        try FileManager.default.createDirectory(at: fixture.root.appendingPathComponent(".zig-cache"), withIntermediateDirectories: true)
        #expect(ProjectArtifactService.discover(roots: [fixture.root.path]).isEmpty)
        _ = try fixture.file("build.zig")
        #expect(ProjectArtifactService.discover(roots: [fixture.root.path]).first?.kind == ".zig-cache")
    }
}

struct CanonicalPathTests {
    @Test func macOSAliasesResolveToStableRealPaths() throws {
        let fixture = try Fixture(); defer { fixture.clean() }
        let file = try fixture.file("alias")
        let canonical = PathSafety.canonicalPath(file.path)
        #expect(canonical.hasPrefix("/private/tmp/"))
        #expect(PathSafety.canonicalPath(canonical) == canonical)
        #expect(PathSafety.canonicalPath(canonical.replacingOccurrences(of: "/private/tmp/", with: "/tmp/")) == canonical)
        #expect(PathSafety.isSensitiveForReading("/private/var/db/something"))
    }
}
