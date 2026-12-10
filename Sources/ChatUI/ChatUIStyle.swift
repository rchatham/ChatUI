//
//  ChatUIStyle.swift
//  ChatUI
//
//  Created by Reid Chatham on 12/9/26.
//

import SwiftUI

/// The visual choices a host app can change without replacing ChatUI's views.
///
/// Set one with `chatUIStyle(_:)`. Every property has a default that
/// draws ChatUI exactly as it looked before styles existed, so a host changes only what
/// it names:
///
/// ```swift
/// var style = ChatUIStyle.default
/// style.assistant.background = .init(light: .white, dark: .black)
/// style.composer.background = .glass
/// ChatView(messageService: service).chatUIStyle(style)
/// ```
public struct ChatUIStyle: Equatable, Sendable {
    /// The bubble of a message the person sent.
    public var user: Bubble
    /// The bubble of a reply.
    public var assistant: Bubble
    /// The bubble of an agent's progress note.
    public var agentEvent: Bubble
    public var transcript: Transcript
    public var composer: Composer
    public var toolCall: ToolCall

    public init(
        user: Bubble = .defaultUser,
        assistant: Bubble = .defaultAssistant,
        agentEvent: Bubble = .defaultAgentEvent,
        transcript: Transcript = Transcript(),
        composer: Composer = Composer(),
        toolCall: ToolCall = ToolCall()
    ) {
        self.user = user
        self.assistant = assistant
        self.agentEvent = agentEvent
        self.transcript = transcript
        self.composer = composer
        self.toolCall = toolCall
    }

    /// ChatUI's own look.
    public static let `default` = ChatUIStyle()

    func bubble(for role: ChatMessageRole) -> Bubble {
        switch role {
        case .user: user
        case .assistant: assistant
        case .agentEvent: agentEvent
        }
    }
}

/// Who a message is from, as far as its appearance goes.
public enum ChatMessageRole: Hashable, Sendable {
    case user
    case assistant
    case agentEvent
}

extension ChatMessageInfo {
    /// An agent event wins over the other two flags, as it always has for colors.
    var chatMessageRole: ChatMessageRole {
        if isAgentEvent { return .agentEvent }
        return isUser ? .user : .assistant
    }
}

extension ChatUIStyle {
    /// A color with a value for each appearance.
    public struct AdaptiveColor: Equatable, Sendable {
        public var light: Color
        public var dark: Color

        public init(light: Color, dark: Color) {
            self.light = light
            self.dark = dark
        }

        /// One color for both appearances. Pass an asset or system color that adapts by itself.
        public init(_ color: Color) {
            self.light = color
            self.dark = color
        }

        public func resolve(in colorScheme: ColorScheme) -> Color {
            colorScheme == .dark ? dark : light
        }
    }

    /// The radius of each corner, in reading order terms so a tail follows the layout direction.
    public struct CornerRadii: Equatable, Sendable {
        public var topLeading: CGFloat
        public var bottomLeading: CGFloat
        public var bottomTrailing: CGFloat
        public var topTrailing: CGFloat

        public init(topLeading: CGFloat, bottomLeading: CGFloat, bottomTrailing: CGFloat, topTrailing: CGFloat) {
            self.topLeading = topLeading
            self.bottomLeading = bottomLeading
            self.bottomTrailing = bottomTrailing
            self.topTrailing = topTrailing
        }

        public init(_ radius: CGFloat) {
            self.init(topLeading: radius, bottomLeading: radius, bottomTrailing: radius, topTrailing: radius)
        }

        /// The shared radius, when all four corners match.
        var uniform: CGFloat? {
            topLeading == bottomLeading && bottomLeading == bottomTrailing && bottomTrailing == topTrailing
                ? topLeading
                : nil
        }
    }

    public struct Bubble: Equatable, Sendable {
        public var foreground: AdaptiveColor
        public var background: AdaptiveColor
        /// A hairline around the bubble. `nil` draws none.
        public var border: AdaptiveColor?
        public var borderWidth: CGFloat
        public var font: Font
        public var padding: EdgeInsets
        public var cornerRadii: CornerRadii
        /// The least space kept free on the side the bubble does not hug. `nil` keeps
        /// the system's default spacer length.
        public var minimumOppositeSpacing: CGFloat?

        public init(
            foreground: AdaptiveColor,
            background: AdaptiveColor,
            border: AdaptiveColor? = nil,
            borderWidth: CGFloat = 1,
            font: Font = .system(size: 16),
            padding: EdgeInsets = EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10),
            cornerRadii: CornerRadii = CornerRadii(10),
            minimumOppositeSpacing: CGFloat? = nil
        ) {
            self.foreground = foreground
            self.background = background
            self.border = border
            self.borderWidth = borderWidth
            self.font = font
            self.padding = padding
            self.cornerRadii = cornerRadii
            self.minimumOppositeSpacing = minimumOppositeSpacing
        }

        public static let defaultUser = Bubble(
            foreground: AdaptiveColor(light: .black, dark: .white),
            background: AdaptiveColor(light: .gray.opacity(0.2), dark: .gray.opacity(0.5))
        )

        public static let defaultAssistant = Bubble(
            foreground: AdaptiveColor(.white),
            background: AdaptiveColor(.blue)
        )

        public static let defaultAgentEvent = Bubble(
            foreground: AdaptiveColor(.secondary),
            background: AdaptiveColor(light: .gray.opacity(0.1), dark: .gray.opacity(0.3))
        )
    }

    public struct Transcript: Equatable, Sendable {
        /// The space around the whole list of messages.
        public var contentPadding: CGFloat
        /// The space between messages. `nil` keeps the system's default stack spacing.
        public var messageSpacing: CGFloat?
        /// The name above a message that has an author.
        public var authorNameFont: Font
        public var authorNameColor: AdaptiveColor

        public init(
            contentPadding: CGFloat = 16,
            messageSpacing: CGFloat? = nil,
            authorNameFont: Font = .caption,
            authorNameColor: AdaptiveColor = AdaptiveColor(.secondary)
        ) {
            self.contentPadding = contentPadding
            self.messageSpacing = messageSpacing
            self.authorNameFont = authorNameFont
            self.authorNameColor = authorNameColor
        }
    }

    public struct Composer: Equatable, Sendable {
        /// What the input field is drawn on.
        public enum Background: Equatable, Sendable {
            case color(AdaptiveColor)
            /// The system's regular material.
            case material
            /// Liquid Glass where the system has it, the regular material elsewhere.
            case glass
        }

        public var placeholder: String
        public var cornerRadius: CGFloat
        public var background: Background
        /// The outline of the field at rest. `nil` draws none. Recording always shows its own.
        public var stroke: AdaptiveColor?
        public var strokeWidth: CGFloat
        /// The line between the transcript and the composer.
        public var showsTopDivider: Bool
        /// The Send button when there is something to send. `nil` uses the accent color.
        public var sendTint: Color?
        public var sendDisabledTint: Color
        /// The Stop button. `nil` uses the accent color.
        public var stopTint: Color?

        public init(
            placeholder: String = "Enter your prompt",
            cornerRadius: CGFloat = 30,
            background: Background = .color(Composer.defaultBackgroundColor),
            stroke: AdaptiveColor? = AdaptiveColor(light: .black.opacity(0.3), dark: .white.opacity(0.6)),
            strokeWidth: CGFloat = 1,
            showsTopDivider: Bool = true,
            sendTint: Color? = nil,
            sendDisabledTint: Color = .gray.opacity(0.5),
            stopTint: Color? = nil
        ) {
            self.placeholder = placeholder
            self.cornerRadius = cornerRadius
            self.background = background
            self.stroke = stroke
            self.strokeWidth = strokeWidth
            self.showsTopDivider = showsTopDivider
            self.sendTint = sendTint
            self.sendDisabledTint = sendDisabledTint
            self.stopTint = stopTint
        }

        public static var defaultBackgroundColor: AdaptiveColor {
            #if os(iOS)
            AdaptiveColor(light: .white.opacity(0.9), dark: .black.opacity(0.3))
            #else
            AdaptiveColor(light: .black.opacity(0.15), dark: .black.opacity(0.3))
            #endif
        }
    }

    public struct ToolCall: Equatable, Sendable {
        public var successTint: Color
        public var failureTint: Color
        /// The icon of an agent's card. `nil` uses the accent color.
        public var agentTint: Color?

        public init(successTint: Color = .green, failureTint: Color = .red, agentTint: Color? = nil) {
            self.successTint = successTint
            self.failureTint = failureTint
            self.agentTint = agentTint
        }
    }
}

// MARK: - Environment

private struct ChatUIStyleKey: EnvironmentKey {
    static let defaultValue = ChatUIStyle.default
}

/// Builds the view shown beside a message's bubble, or `nil` for none.
public typealias ChatMessageAvatar = @MainActor @Sendable (ChatMessageRole) -> AnyView?

/// Builds the view shown beside a message's bubble from its role and author, or `nil` for none.
public typealias ChatMessageAuthorAvatar = @MainActor @Sendable (ChatMessageRole, ChatMessageAuthor?) -> AnyView?

private struct ChatMessageAvatarKey: EnvironmentKey {
    static let defaultValue: ChatMessageAuthorAvatar? = nil
}

private struct ChatHiddenToolCallNamesKey: EnvironmentKey {
    static let defaultValue: Set<String> = []
}

extension EnvironmentValues {
    public var chatUIStyle: ChatUIStyle {
        get { self[ChatUIStyleKey.self] }
        set { self[ChatUIStyleKey.self] = newValue }
    }

    var chatMessageAvatar: ChatMessageAuthorAvatar? {
        get { self[ChatMessageAvatarKey.self] }
        set { self[ChatMessageAvatarKey.self] = newValue }
    }

    var chatHiddenToolCallNames: Set<String> {
        get { self[ChatHiddenToolCallNamesKey.self] }
        set { self[ChatHiddenToolCallNamesKey.self] = newValue }
    }
}

extension View {
    /// Sets how ChatUI's views in this hierarchy look.
    public func chatUIStyle(_ style: ChatUIStyle) -> some View {
        environment(\.chatUIStyle, style)
    }

    /// Puts a view beside each top-level message's bubble, on the side the bubble hugs.
    ///
    /// Return `nil` for a role that should have none. Replies inside a thread never get one.
    public func chatMessageAvatar(_ avatar: @escaping ChatMessageAvatar) -> some View {
        environment(\.chatMessageAvatar, { role, _ in avatar(role) })
    }

    /// Puts a view beside each top-level message's bubble, chosen by its role and author,
    /// for conversations where several assistants reply.
    ///
    /// Return `nil` for a message that should have none. Replies inside a thread never get one.
    public func chatMessageAuthorAvatar(_ avatar: @escaping ChatMessageAuthorAvatar) -> some View {
        environment(\.chatMessageAvatar, avatar)
    }

    /// Leaves tool calls with these names out of the message rows, for calls the host
    /// presents itself (for example in `supplementaryContent`). Nothing is hidden by default.
    public func chatHidesToolCalls(named names: Set<String>) -> some View {
        environment(\.chatHiddenToolCallNames, names)
    }
}

// MARK: - Drawing

extension View {
    /// Clips to the bubble's corners and draws its border.
    ///
    /// Matching corners take the path ChatUI has always used, so the default look does not move.
    @ViewBuilder
    func chatBubbleShape(_ bubble: ChatUIStyle.Bubble, colorScheme: ColorScheme) -> some View {
        if let radius = bubble.cornerRadii.uniform {
            cornerRadius(radius)
                .overlay {
                    if let border = bubble.border {
                        RoundedRectangle(cornerRadius: radius)
                            .strokeBorder(border.resolve(in: colorScheme), lineWidth: bubble.borderWidth)
                    }
                }
        } else {
            let shape = UnevenRoundedRectangle(
                topLeadingRadius: bubble.cornerRadii.topLeading,
                bottomLeadingRadius: bubble.cornerRadii.bottomLeading,
                bottomTrailingRadius: bubble.cornerRadii.bottomTrailing,
                topTrailingRadius: bubble.cornerRadii.topTrailing
            )
            clipShape(shape)
                .overlay {
                    if let border = bubble.border {
                        shape.strokeBorder(border.resolve(in: colorScheme), lineWidth: bubble.borderWidth)
                    }
                }
        }
    }

    /// Draws the composer's field background, clipped to its rounded shape, with its shadow.
    @ViewBuilder
    func chatComposerBackground(_ composer: ChatUIStyle.Composer, colorScheme: ColorScheme) -> some View {
        let shape = RoundedRectangle(cornerRadius: composer.cornerRadius)
        switch composer.background {
        case .color(let color):
            background(color.resolve(in: colorScheme))
                .clipShape(shape)
                .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
        case .material:
            background(.regularMaterial)
                .clipShape(shape)
                .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
        case .glass:
            // Glass carries its own edge and shadow.
            if #available(iOS 26.0, macOS 26.0, watchOS 26.0, *) {
                glassEffect(.regular, in: shape)
            } else {
                background(.regularMaterial)
                    .clipShape(shape)
                    .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
            }
        }
    }
}
