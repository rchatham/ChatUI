//
//  CollapsibleMessageView.swift
//  LangTools_Example
//
//  Created by Reid Chatham on 2/15/25.
//

import Foundation
import SwiftUI


struct CollapsibleMessageView<Message: ChatMessageInfo>: View {
    @ObservedObject var message: Message
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.chatUIStyle) private var style
    @Environment(\.chatMessageAvatar) private var avatar
    @Environment(\.chatHiddenToolCallNames) private var hiddenToolCallNames
    @State private var isExpanded = false
    /// A reply inside a thread. It is already indented under its parent, so it gets no avatar.
    private let isNested: Bool
    @Binding var parentIsExpanded: Bool?
    @Binding var expandedToolCallRoute: ToolCallExpansionRoute?

    init(
        message: Message,
        parentIsExpanded: Binding<Bool?>,
        expandedToolCallRoute: Binding<ToolCallExpansionRoute?> = .constant(nil),
        isNested: Bool = false
    ) {
        self.message = message
        self.isNested = isNested
        self._parentIsExpanded = parentIsExpanded
        self._expandedToolCallRoute = expandedToolCallRoute
    }

    var isHidden: Bool {
        !hasText && visibleToolCalls.isEmpty && message.childChatMessages.isEmpty
    }

    /// The calls this hierarchy shows; hosts can hide calls they render themselves.
    private var visibleToolCalls: [ChatToolCall] {
        Self.visibleToolCalls(message.toolCalls, hiding: hiddenToolCallNames)
    }

    static func visibleToolCalls(_ calls: [ChatToolCall], hiding names: Set<String>) -> [ChatToolCall] {
        guard !names.isEmpty else { return calls }
        return calls.filter { !names.contains($0.name) }
    }

    private var hasText: Bool {
        !(message.text?.isEmpty ?? true)
    }

    private var showsMessageBubble: Bool {
        hasText || !message.childChatMessages.isEmpty
    }

    var body: some View {
        if !isHidden {
            VStack(alignment: .leading, spacing: 4) {
                // Main message bubble. Tool-only assistant messages omit the empty bubble,
                // while legacy textless messages retain their child disclosure control.
                if showsMessageBubble {
                    messageBubble
                }

                if !visibleToolCalls.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(visibleToolCalls.enumerated()), id: \.offset) { index, toolCall in
                            ToolCallView(
                                toolCall: toolCall,
                                route: ToolCallExpansionRoute(
                                    messageID: message.uuid,
                                    index: index,
                                    toolCallID: toolCall.id
                                ),
                                expandedRoute: $expandedToolCallRoute
                            )
                        }
                    }
                }

                // Child messages
                if isExpanded {
                    childMessagesView
                }
            }
        }
    }

    @ViewBuilder
    private var messageBubble: some View {
        if !hasText && !message.childChatMessages.isEmpty {
            Button(action: action) {
                messageView
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityIdentifier("message-bubble-\(message.uuid.uuidString)")
            .accessibilityLabel("Replies")
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
            .accessibilityHint(isExpanded ? "Hide replies" : "Show replies")
        } else {
            Button(action: action) {
                messageView
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityIdentifier("message-bubble-\(message.uuid.uuidString)")
        }
    }

    var messageView: some View {
        let bubble = style.bubble(for: message.chatMessageRole)
        let avatarView = isNested ? nil : avatar?(message.chatMessageRole, message.author)
        return HStack(alignment: avatarView == nil ? .center : .bottom) {
            if message.isUser { Spacer(minLength: bubble.minimumOppositeSpacing) }
            if !message.isUser, let avatarView { avatarView }
            VStack(alignment: .leading, spacing: 2) {
                if !message.isUser, !isNested, let author = message.author {
                    Text(author.name)
                        .font(style.transcript.authorNameFont)
                        .foregroundColor(style.transcript.authorNameColor.resolve(in: colorScheme))
                        .padding(.leading, 4)
                        .accessibilityIdentifier("message-author-\(message.uuid.uuidString)")
                }
                HStack {
                    if !message.childChatMessages.isEmpty {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.system(size: 12))
                            .foregroundColor(messageColor.opacity(0.7))
                    }
                    if let text = message.text, !text.isEmpty {
                        Text(text)
                            .font(bubble.font)
                            .foregroundColor(messageColor)
                    }
                }
                .padding(bubble.padding)
                .background(backgroundColor)
                .chatBubbleShape(bubble, colorScheme: colorScheme)
            }
            if message.isUser, let avatarView { avatarView }
            if message.isAssistant { Spacer(minLength: bubble.minimumOppositeSpacing) }
        }
    }

    var childMessagesView: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(message.childChatMessages) { childMessage in
                let binding = Binding<Bool?>(
                    get: { isExpanded },
                    set: { val in isExpanded = val ?? false })
                CollapsibleMessageView(
                    message: childMessage,
                    parentIsExpanded: binding,
                    expandedToolCallRoute: $expandedToolCallRoute,
                    isNested: true
                )
                .padding(.leading, 16)
            }
        }
        .padding(.top, 4)
        .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .top)))
        .overlay(
            Rectangle()
                .frame(width: 2)
                .foregroundColor(Color.gray.opacity(0.3))
                .padding(.leading, 7),
            alignment: .leading
        )
    }

    var action: () -> Void {
        return {
            if !message.childChatMessages.isEmpty {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } else {
                withAnimation(.easeInOut(duration: 0.2)) {
                    parentIsExpanded = false
                }
            }
        }
    }

    private var messageColor: Color {
        style.bubble(for: message.chatMessageRole).foreground.resolve(in: colorScheme)
    }

    private var backgroundColor: Color {
        style.bubble(for: message.chatMessageRole).background.resolve(in: colorScheme)
    }
}
