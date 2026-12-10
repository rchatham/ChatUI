//
//  ChatUIDefaultLookSnapshotTests.swift
//  ChatUITests
//
//  Renders the transcript and composer as ChatUI draws them with no style set, for
//  review and for comparing one commit's default look against another's.
//

import Combine
import SwiftUI
import Testing
@testable import ChatUI
#if canImport(AppKit)
import AppKit
#endif

@MainActor
struct ChatUIDefaultLookSnapshotTests {
    @Test func renderDefaultLookLight() throws {
        try StyleSnapshot.render(StyleSnapshot.sampleChat(), name: "default-light", colorScheme: .light)
    }

    @Test func renderDefaultLookDark() throws {
        try StyleSnapshot.render(StyleSnapshot.sampleChat(), name: "default-dark", colorScheme: .dark)
    }
}

/// Shared by the style snapshot tests. Uses only API that predates `ChatUIStyle`, so this
/// file also builds on an older commit to capture what the default looked like there.
@MainActor
enum StyleSnapshot {
    /// Set `CHATUI_STYLE_SNAPSHOT_DIR` to choose where the PNG files go.
    static var outputDirectory: URL {
        let path = ProcessInfo.processInfo.environment["CHATUI_STYLE_SNAPSHOT_DIR"]
            ?? NSTemporaryDirectory() + "chatui-style-screenshots"
        return URL(fileURLWithPath: path, isDirectory: true)
    }

    /// A short conversation with one row of every kind, above the composer.
    static func sampleChat() -> some View {
        let prompt = StyleSnapshotMessage(text: "Plan my Tuesday around the dentist")
        let note = StyleSnapshotMessage(text: "Checking your calendar", isUser: false, isAssistant: false)
        let reply = StyleSnapshotMessage(
            text: "You're free after 2:30. I blocked 3 to 5 for deep work and moved standup to 10.",
            toolCalls: [
                ChatToolCall(id: "t1", name: "list_events", kind: .tool, status: .success, result: "3 events"),
                ChatToolCall(id: "a1", name: "CalendarAgent", kind: .agent, status: .failure, result: "Timed out"),
            ],
            isUser: false
        )
        let service = StyleSnapshotMessageService(messages: [prompt, note, reply])
        let composer = MessageComposerView.ViewModel(messageService: service)
        return VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading) {
                ForEach(service.chatMessages, id: \.uuid) { message in
                    MessageListRow(message: message, composerViewModel: composer, supplementaryContent: { _ in nil })
                }
            }
            .padding(16)
            MessageComposerView(viewModel: composer)
        }
    }

    static func render<Content: View>(
        _ view: Content,
        name: String,
        colorScheme: ColorScheme,
        width: CGFloat = 390,
        height: CGFloat = 330
    ) throws {
        #if canImport(AppKit)
        // A hosting view in a window, not ImageRenderer, so the text field draws too.
        let appearance = NSAppearance(named: colorScheme == .dark ? .darkAqua : .aqua)
        let root = view
            .frame(width: width, height: height, alignment: .top)
            .background(colorScheme == .dark ? Color.black : Color.white)
            .environment(\.colorScheme, colorScheme)
        let host = NSHostingView(rootView: root)
        host.appearance = appearance
        host.frame = NSRect(x: 0, y: 0, width: width, height: height)
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.appearance = appearance
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        defer { window.contentView = nil }

        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else {
            Issue.record("Failed to make a bitmap for \(name)")
            return
        }
        host.cacheDisplay(in: host.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]) else {
            Issue.record("Failed to encode \(name)")
            return
        }
        try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
        let url = outputDirectory.appendingPathComponent("\(name).png")
        try png.write(to: url)
        print("📸 wrote \(url.path)")
        #else
        Issue.record("Screenshot rendering requires macOS/AppKit host")
        #endif
    }
}

final class StyleSnapshotMessageService: ChatMessageService, @unchecked Sendable {
    @Published private(set) var chatMessages: [StyleSnapshotMessage]

    init(messages: [StyleSnapshotMessage]) {
        chatMessages = messages
    }

    func send(message: String, stream: Bool) async throws {}
    func handleError(error: any Error) -> ChatAlertInfo? { nil }
    func deleteMessage(id: UUID) {}
}

final class StyleSnapshotMessage: ChatMessageInfo, @unchecked Sendable {
    let uuid = UUID()
    var id: UUID { uuid }
    let text: String?
    let toolCalls: [ChatToolCall]
    let childChatMessages: [StyleSnapshotMessage] = []
    let isUser: Bool
    let isAssistant: Bool
    var isAgentEvent: Bool { !isUser && !isAssistant }
    /// Only set by tests of multi-assistant chats; older commits ignore it.
    let author: ChatMessageAuthor?

    init(
        text: String?,
        toolCalls: [ChatToolCall] = [],
        isUser: Bool = true,
        isAssistant: Bool? = nil,
        author: ChatMessageAuthor? = nil
    ) {
        self.text = text
        self.toolCalls = toolCalls
        self.isUser = isUser
        self.isAssistant = isAssistant ?? !isUser
        self.author = author
    }

    static func == (lhs: StyleSnapshotMessage, rhs: StyleSnapshotMessage) -> Bool {
        lhs.uuid == rhs.uuid
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(uuid)
    }
}
