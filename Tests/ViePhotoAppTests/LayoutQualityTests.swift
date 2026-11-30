import AppKit
import XCTest
import ViePhotoCore
@testable import ViePhoto

/// Layout quality sweep (20/11/2026): in both languages and at the minimum and default window
/// sizes, no visible label or button title is clipped, and sibling controls never overlap
/// or touch. Covers the home page and the workspace with the main tools and every page.
@MainActor final class LayoutQualityTests: XCTestCase {
    struct Problem: CustomStringConvertible {
        let context: String, kind: String, detail: String
        var description: String { "[\(context)] \(kind): \(detail)" }
    }

    private func all(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(all) }
    private func name(_ view: NSView) -> String {
        if let id = view.identifier?.rawValue, !id.hasPrefix("_") { return id }
        if let button = view as? NSButton, !button.title.isEmpty { return "\(type(of: view))“\(button.title)”" }
        if let field = view as? NSTextField, !field.stringValue.isEmpty { return "\(type(of: view))“\(field.stringValue.prefix(40))”" }
        return "\(type(of: view))"
    }
    /// Visible on screen: not hidden, has area, and inside every ancestor's visible rect.
    private func visible(_ view: NSView, in root: NSView) -> Bool {
        guard !view.isHiddenOrHasHiddenAncestor, view.frame.width > 0.5, view.frame.height > 0.5, view.window != nil else { return false }
        let rect = view.convert(view.bounds, to: root)
        return root.bounds.intersects(rect) && !view.visibleRect.isEmpty
    }

    /// Text that needs more width than its control gives it.
    private func clipped(in root: NSView, context: String) -> [Problem] {
        var problems: [Problem] = []
        for view in all(root) where visible(view, in: root) {
            if let field = view as? NSTextField, !field.isEditable, !field.stringValue.isEmpty, let cell = field.cell, !cell.wraps {
                let text = field.attributedStringValue.size().width, room = cell.titleRect(forBounds: field.bounds).width
                if text > room + 0.5 { problems.append(Problem(context: context, kind: "chữ bị cắt", detail: "\(name(field)) cần \(Int(text.rounded())) pt, có \(Int(room.rounded())) pt")) }
            } else if let button = view as? NSButton, !(button is NSPopUpButton), !button.title.isEmpty, button.imagePosition != .imageOnly, let cell = button.cell {
                let text = button.attributedTitle.size().width, room = cell.titleRect(forBounds: button.bounds).width
                if text > room + 0.5 { problems.append(Problem(context: context, kind: "nút bị cắt", detail: "\(name(button)) cần \(Int(text.rounded())) pt, có \(Int(room.rounded())) pt")) }
            } else if let popup = view as? NSPopUpButton, let title = popup.titleOfSelectedItem, !title.isEmpty, let cell = popup.cell {
                let text = NSAttributedString(string: title, attributes: [.font: popup.font ?? .systemFont(ofSize: 13)]).size().width
                let room = cell.titleRect(forBounds: popup.bounds).width
                if text > room + 0.5 { problems.append(Problem(context: context, kind: "menu bị cắt", detail: "\(name(popup)) “\(title)” cần \(Int(text.rounded())) pt, có \(Int(room.rounded())) pt")) }
            }
        }
        return problems
    }

    /// Controls in the same container that overlap or sit closer than 4 pt side by side.
    private func crowded(in root: NSView, context: String) -> [Problem] {
        var problems: [Problem] = []
        for container in all(root) where visible(container, in: root) && !(container is NSStackView) && !(container is NSScrollView) && !(container is NSClipView) {
            let items = container.subviews.filter { ($0 is NSControl || $0 is NSTextField || $0 is GlassSurface) && visible($0, in: root) }
            for (i, a) in items.enumerated() { for b in items.dropFirst(i + 1) {
                let fa = a.frame, fb = b.frame
                let verticalOverlap = min(fa.maxY, fb.maxY) - max(fa.minY, fb.minY), horizontalOverlap = min(fa.maxX, fb.maxX) - max(fa.minX, fb.minX)
                if verticalOverlap > 2 && horizontalOverlap > 0.5 {
                    // Intentional layering: a control over the card it belongs to, the overlapping
                    // foreground/background wells, and the resize handle on the inspector's edge.
                    if fa.contains(fb) || fb.contains(fa) || (a is NSColorWell && b is NSColorWell) || a is SidebarDivider || b is SidebarDivider { continue }
                    problems.append(Problem(context: context, kind: "chồng nhau", detail: "\(name(a)) ∩ \(name(b)) trong \(name(container))"))
                } else if verticalOverlap > 2, -horizontalOverlap < 3.9, horizontalOverlap <= 0.5 {
                    problems.append(Problem(context: context, kind: "sát nhau", detail: "\(name(a)) ↔ \(name(b)) cách \(String(format: "%.1f", -horizontalOverlap)) pt trong \(name(container))"))
                }
            } }
        }
        return problems
    }

    /// A very long file name is shortened in the middle (extension kept) in the tab and the
    /// title capsule; it never runs under the tab's close button or into the tool options.
    func testLongFileNameStaysInsideTabAndTitle() async throws {
        let suite = "LayoutQuality-" + UUID().uuidString, defaults = UserDefaults(suiteName: suite)!
        let loc = L10n(choice: .vietnamese), (d, p) = try await PaintLiveTests().fixture(), c = DocumentCoordinator(localization: loc, pipeline: p)
        let host = WorkspaceWindowController(preferences: WorkspacePreferences(defaults: defaults), localization: loc, restoreFrame: false), root = host.workspaceView
        host.showWindow(nil); host.window!.setFrame(NSRect(x: 20, y: 20, width: 1100, height: 700), display: true)
        let name = "Ảnh chụp màn hình hồ sơ khách hàng tháng mười một năm 2026 bản cuối cùng đã duyệt (2).png"
        d.fileURL = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try c.add(d); root.refreshDocuments(c); host.reloadLayout(); root.layoutSubtreeIfNeeded()
        let tabs = root.tabBar
        XCTAssertEqual(tabs.titles.count, 1)
        let label = tabs.titles[0], pill = label.superview!
        let close = tabs.subviews.first { $0 !== pill && $0.frame.intersects(pill.frame) }!
        let labelInTabs = pill.convert(label.frame, to: tabs)
        XCTAssertEqual(label.stringValue, name); XCTAssertEqual(label.lineBreakMode, .byTruncatingMiddle)
        XCTAssertLessThanOrEqual(labelInTabs.maxX, close.frame.minX - 4, "the name stops before the close button")
        XCTAssertGreaterThanOrEqual(labelInTabs.minX, pill.frame.minX + 8)
        XCTAssertLessThanOrEqual(pill.frame.maxX, tabs.bounds.maxX + 0.5)
        XCTAssertEqual(pill.toolTip, name)
        let title = root.documentTitle
        XCTAssertEqual(title.lineBreakMode, .byTruncatingMiddle)
        XCTAssertLessThanOrEqual(root.titleGlass.frame.width, 280)
        XCTAssertLessThanOrEqual(title.frame.maxX, root.titleGlass.content.bounds.maxX - 8)
        XCTAssertFalse(root.titleGlass.frame.intersects(root.optionsGlass.frame), "title capsule stays clear of the tool options")
        XCTAssertEqual(root.titleGlass.toolTip, d.fileURL!.path)
        d.fileURL = nil; host.close(); c.remove(d.model.id); defaults.removePersistentDomain(forName: suite)
    }

    func testNoClippedTextOrCrowdedControlsAcrossTheWorkspace() async throws {
        var problems: [Problem] = []
        for language in [InterfaceLanguage.vietnamese, .english] {
            for size in [NSSize(width: 1100, height: 700), NSSize(width: 1280, height: 800)] {
                let loc = L10n(choice: language), tag = "\(language == .vietnamese ? "vi" : "en") \(Int(size.width))×\(Int(size.height))"
                let suite = "LayoutQuality-" + UUID().uuidString, defaults = UserDefaults(suiteName: suite)!
                let (d, p) = try await PaintLiveTests().fixture(), c = DocumentCoordinator(localization: loc, pipeline: p)
                let host = WorkspaceWindowController(preferences: WorkspacePreferences(defaults: defaults), localization: loc, restoreFrame: false)
                let utilities = DocumentUtilitiesController(coordinator: c, localization: loc), root = host.workspaceView
                host.showWindow(nil); host.window!.setFrame(NSRect(origin: NSPoint(x: 20, y: 20), size: size), display: true)
                utilities.attach(to: root)
                c.changed = { [weak root, weak c] in if let c { root?.refreshDocuments(c) } }
                root.refreshDocuments(c); host.reloadLayout(); root.layoutSubtreeIfNeeded()
                problems += clipped(in: root, context: "\(tag) trang chủ") + crowded(in: root, context: "\(tag) trang chủ")
                try c.add(d); root.refreshDocuments(c); host.reloadLayout()
                for tool in [ToolKind.hand, .brush, .move, .marqueeRectangle, .crop, .type] {
                    root.canvas.selectTool(tool); root.refreshDocuments(c); host.reloadLayout(); root.layoutSubtreeIfNeeded()
                    problems += clipped(in: root, context: "\(tag) \(tool.rawValue)") + crowded(in: root, context: "\(tag) \(tool.rawValue)")
                    if d.hasSession { d.cancelSession() }
                }
                root.canvas.selectTool(.hand)
                for page in 1..<root.sidebar.pageButtons.count {
                    root.sidebar.pageButtons[page].performClick(nil)
                    for _ in 0..<10 { try await Task.sleep(for: .milliseconds(20)) }
                    host.reloadLayout(); root.layoutSubtreeIfNeeded()
                    problems += clipped(in: root, context: "\(tag) trang \(page)") + crowded(in: root, context: "\(tag) trang \(page)")
                }
                root.sidebar.pageButtons[0].performClick(nil); utilities.cancelPrivacy(); root.dismissPresentation()
                host.close(); c.remove(d.model.id); defaults.removePersistentDomain(forName: suite)
            }
        }
        // Settings: every category, both languages, at the minimum and default window size.
        for language in [InterfaceLanguage.vietnamese, .english] {
            let suite = "LayoutQuality-" + UUID().uuidString, defaults = UserDefaults(suiteName: suite)!
            let settings = SettingsWindowController(preferences: WorkspacePreferences(defaults: defaults), localization: L10n(choice: language))
            settings.showWindow(nil)
            for size in [NSSize(width: 800, height: 560), NSSize(width: 944, height: 700)] {
                settings.window!.setContentSize(size)
                for category in SettingsCategory.allCases {
                    settings.selectCategory(category.rawValue); settings.window!.contentView!.layoutSubtreeIfNeeded()
                    let root = settings.window!.contentView!, tag = "\(language == .vietnamese ? "vi" : "en") cài đặt \(Int(size.width)) \(category)"
                    problems += clipped(in: root, context: tag) + crowded(in: root, context: tag)
                }
            }
            settings.close(); defaults.removePersistentDomain(forName: suite)
        }
        // De-duplicate identical findings across states for a readable report.
        var seen = Set<String>(), unique: [Problem] = []
        for problem in problems where seen.insert(problem.kind + problem.detail + problem.context.prefix(2)).inserted { unique.append(problem) }
        for problem in unique { print("LAYOUT " + problem.description) }
        XCTAssertTrue(unique.isEmpty, "\(unique.count) layout problems — see LAYOUT lines")
    }
}
