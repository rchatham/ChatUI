//
//  ChatUIStyleTests.swift
//  ChatUITests
//
//  Pins the default style to the look ChatUI had before styles existed, and renders a
//  custom style for review.
//

import SwiftUI
import Testing
@testable import ChatUI

@MainActor
struct ChatUIStyleTests {
    typealias AdaptiveColor = ChatUIStyle.AdaptiveColor

    @Test func environmentDefaultsToTheDefaultStyle() {
        let environment = EnvironmentValues()
        #expect(environment.chatUIStyle == .default)
        #expect(environment.chatMessageAvatar == nil)
    }

    @Test func defaultBubblesKeepTheOriginalColors() {
        let style = ChatUIStyle.default
        #expect(style.user.foreground == AdaptiveColor(light: .black, dark: .white))
        #expect(style.user.background == AdaptiveColor(light: .gray.opacity(0.2), dark: .gray.opacity(0.5)))
        #expect(style.assistant.foreground == AdaptiveColor(.white))
        #expect(style.assistant.background == AdaptiveColor(.blue))
        #expect(style.agentEvent.foreground == AdaptiveColor(.secondary))
        #expect(style.agentEvent.background == AdaptiveColor(light: .gray.opacity(0.1), dark: .gray.opacity(0.3)))
    }

    @Test func defaultBubblesKeepTheOriginalShape() {
        for bubble in [ChatUIStyle.default.user, ChatUIStyle.default.assistant, ChatUIStyle.default.agentEvent] {
            #expect(bubble.font == .system(size: 16))
            #expect(bubble.padding == EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10))
            #expect(bubble.cornerRadii.uniform == 10)
            #expect(bubble.border == nil)
            #expect(bubble.minimumOppositeSpacing == nil)
        }
    }

    @Test func defaultTranscriptComposerAndToolCallsKeepTheOriginalValues() {
        let style = ChatUIStyle.default
        #expect(style.transcript.contentPadding == 16)
        #expect(style.transcript.messageSpacing == nil)

        #expect(style.composer.placeholder == "Enter your prompt")
        #expect(style.composer.cornerRadius == 30)
        #expect(style.composer.background == .color(ChatUIStyle.Composer.defaultBackgroundColor))
        #expect(style.composer.stroke == AdaptiveColor(light: .black.opacity(0.3), dark: .white.opacity(0.6)))
        #expect(style.composer.strokeWidth == 1)
        #expect(style.composer.showsTopDivider)
        #expect(style.composer.sendTint == nil)
        #expect(style.composer.sendDisabledTint == .gray.opacity(0.5))
        #expect(style.composer.stopTint == nil)

        #expect(style.toolCall.successTint == .green)
        #expect(style.toolCall.failureTint == .red)
        #expect(style.toolCall.agentTint == nil)
    }

    @Test func adaptiveColorResolvesPerAppearance() {
        let color = AdaptiveColor(light: .red, dark: .green)
        #expect(color.resolve(in: .light) == .red)
        #expect(color.resolve(in: .dark) == .green)
        #expect(AdaptiveColor(.orange).resolve(in: .dark) == .orange)
    }

    @Test func cornerRadiiReportAUniformRadiusOnlyWhenAllMatch() {
        #expect(ChatUIStyle.CornerRadii(12).uniform == 12)
        let tailed = ChatUIStyle.CornerRadii(topLeading: 18, bottomLeading: 4, bottomTrailing: 18, topTrailing: 18)
        #expect(tailed.uniform == nil)
    }

    @Test func agentEventsTakeTheirOwnBubble() {
        var style = ChatUIStyle.default
        style.agentEvent.cornerRadii = .init(2)
        let event = StyleSnapshotMessage(text: "Working", isUser: false, isAssistant: false)
        let prompt = StyleSnapshotMessage(text: "Hi")
        let reply = StyleSnapshotMessage(text: "Hello", isUser: false)
        #expect(event.chatMessageRole == .agentEvent)
        #expect(prompt.chatMessageRole == .user)
        #expect(reply.chatMessageRole == .assistant)
        #expect(style.bubble(for: event.chatMessageRole).cornerRadii.uniform == 2)
        #expect(style.bubble(for: reply.chatMessageRole) == style.assistant)
    }

    // MARK: - Renders for review

    @Test func messagesHaveNoAuthorByDefault() {
        /// Declares only what predates authors, so `author` comes from the protocol's default.
        final class Plain: ChatMessageInfo, @unchecked Sendable {
            let uuid = UUID()
            var id: UUID { uuid }
            let text: String? = "Hi"
            var childChatMessages: [Plain] { [] }
            let isUser = false
            let isAssistant = true
            let isAgentEvent = false
            static func == (lhs: Plain, rhs: Plain) -> Bool { lhs.uuid == rhs.uuid }
            func hash(into hasher: inout Hasher) { hasher.combine(uuid) }
        }
        #expect(Plain().author == nil)
        #expect(ChatUIStyle.default.transcript.authorNameFont == .caption)
        #expect(ChatUIStyle.default.transcript.authorNameColor == AdaptiveColor(.secondary))
    }

    @Test func authorsAreCodable() throws {
        let author = ChatMessageAuthor(id: "bot-1", name: "Researcher")
        let decoded = try JSONDecoder().decode(ChatMessageAuthor.self, from: JSONEncoder().encode(author))
        #expect(decoded == author)
    }

    /// Two assistants in one conversation: each reply is named and has its own avatar.
    @Test func renderGroupChatLight() throws {
        try StyleSnapshot.render(groupChat, name: "group-light", colorScheme: .light, height: 200)
    }

    @Test func renderGroupChatDark() throws {
        try StyleSnapshot.render(groupChat, name: "group-dark", colorScheme: .dark, height: 200)
    }

    private var groupChat: some View {
        let planner = ChatMessageAuthor(id: "planner", name: "Planner")
        let chef = ChatMessageAuthor(id: "chef", name: "Chef")
        let service = StyleSnapshotMessageService(messages: [
            StyleSnapshotMessage(text: "@Planner @Chef dinner for six on Friday?"),
            StyleSnapshotMessage(text: "Friday at 7 works; nobody has a conflict.", isUser: false, author: planner),
            StyleSnapshotMessage(text: "A make-ahead lasagna and a green salad.", isUser: false, author: chef),
        ])
        let composer = MessageComposerView.ViewModel(messageService: service)
        return VStack(alignment: .leading) {
            ForEach(service.chatMessages, id: \.uuid) { message in
                MessageListRow(message: message, composerViewModel: composer, supplementaryContent: { _ in nil })
            }
        }
        .padding(16)
        .chatMessageAuthorAvatar { role, author in
            guard role == .assistant, let author else { return nil }
            return AnyView(
                Text(author.name.prefix(1))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 26, height: 26)
                    .background(author.id == "chef" ? Color.orange : Color.teal, in: Circle())
            )
        }
    }

    @Test func renderCustomStyleLight() throws {
        try StyleSnapshot.render(customChat, name: "custom-light", colorScheme: .light)
    }

    @Test func renderCustomStyleDark() throws {
        try StyleSnapshot.render(customChat, name: "custom-dark", colorScheme: .dark)
    }

    /// The sample chat with every part of the style changed and an avatar beside replies.
    private var customChat: some View {
        let ink = AdaptiveColor(light: Color(white: 0.1), dark: Color(white: 0.95))
        let surface = AdaptiveColor(light: .white, dark: Color(white: 0.16))
        let line = AdaptiveColor(light: Color(white: 0.85), dark: Color(white: 0.3))

        var style = ChatUIStyle.default
        style.user = .init(
            foreground: AdaptiveColor(.white),
            background: AdaptiveColor(.indigo),
            padding: EdgeInsets(top: 10, leading: 14, bottom: 10, trailing: 14),
            cornerRadii: .init(topLeading: 18, bottomLeading: 18, bottomTrailing: 4, topTrailing: 18),
            minimumOppositeSpacing: 60
        )
        style.assistant = .init(
            foreground: ink,
            background: surface,
            border: line,
            padding: EdgeInsets(top: 10, leading: 14, bottom: 10, trailing: 14),
            cornerRadii: .init(topLeading: 18, bottomLeading: 4, bottomTrailing: 18, topTrailing: 18),
            minimumOppositeSpacing: 40
        )
        style.agentEvent.cornerRadii = .init(14)
        style.transcript.messageSpacing = 12
        style.composer.placeholder = "Message"
        style.composer.cornerRadius = 22
        style.composer.background = .color(surface)
        style.composer.stroke = line
        style.composer.showsTopDivider = false
        style.composer.sendDisabledTint = .mint
        style.toolCall.successTint = .mint
        style.toolCall.failureTint = .orange
        style.toolCall.agentTint = .indigo

        return StyleSnapshot.sampleChat()
            .chatUIStyle(style)
            .chatMessageAvatar { role in
                guard role == .assistant else { return nil }
                return AnyView(
                    Image(systemName: "sparkles")
                        .font(.system(size: 12))
                        .foregroundStyle(.white)
                        .frame(width: 26, height: 26)
                        .background(Color.mint, in: Circle())
                )
            }
    }
}
