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

        public init(contentPadding: CGFloat = 16, messageSpacing: CGFloat? = nil) {
            self.contentPadding = contentPadding
            self.messageSpacing = messageSpacing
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
        /// How Send and Stop are drawn. The tints above color them either way.
        public var actionButton: ActionButton

        public init(
            placeholder: String = "Enter your prompt",
            cornerRadius: CGFloat = 30,
            background: Background = .color(Composer.defaultBackgroundColor),
            stroke: AdaptiveColor? = AdaptiveColor(light: .black.opacity(0.3), dark: .white.opacity(0.6)),
            strokeWidth: CGFloat = 1,
            showsTopDivider: Bool = true,
            sendTint: Color? = nil,
            sendDisabledTint: Color = .gray.opacity(0.5),
            stopTint: Color? = nil,
            actionButton: ActionButton = .symbol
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
            self.actionButton = actionButton
        }

        /// The shape of the Send and Stop buttons.
        public enum ActionButton: Equatable, Sendable {
            /// A circled SF Symbol in the button's tint: ChatUI's own look.
            case symbol
            /// A plain glyph on a filled shape in the button's tint.
            ///
            /// - Parameters:
            ///   - cornerRadius: Half of `size` or more draws a circle.
            ///   - size: The side of the shape, in points.
            ///   - glyph: The color of the arrow or stop square.
            case filled(cornerRadius: CGFloat, size: CGFloat = 32, glyph: Color)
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

private struct ChatMessageAvatarKey: EnvironmentKey {
    static let defaultValue: ChatMessageAvatar? = nil
}

extension EnvironmentValues {
    public var chatUIStyle: ChatUIStyle {
        get { self[ChatUIStyleKey.self] }
        set { self[ChatUIStyleKey.self] = newValue }
    }

    var chatMessageAvatar: ChatMessageAvatar? {
        get { self[ChatMessageAvatarKey.self] }
        set { self[ChatMessageAvatarKey.self] = newValue }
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
        environment(\.chatMessageAvatar, avatar)
    }
}

// MARK: - Drawing

/// The face of the Send or Stop button.
struct ChatComposerActionLabel: View {
    let style: ChatUIStyle.Composer.ActionButton
    /// The circled symbol drawn by ``ChatUIStyle/Composer/ActionButton/symbol``.
    let symbol: String
    /// The bare glyph drawn on the shape by ``ChatUIStyle/Composer/ActionButton/filled(cornerRadius:size:glyph:)``.
    let glyph: String
    let tint: Color

    var body: some View {
        switch style {
        case .symbol:
            Image(systemName: symbol)
                .font(.system(size: 24))
                .foregroundColor(tint)
        case let .filled(cornerRadius, size, glyphColor):
            Image(systemName: glyph)
                .font(.system(size: size * 0.45, weight: .semibold))
                .foregroundColor(glyphColor)
                .frame(width: size, height: size)
                .background(tint, in: RoundedRectangle(cornerRadius: min(cornerRadius, size / 2)))
        }
    }
}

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
