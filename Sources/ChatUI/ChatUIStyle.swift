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

    /// How the corners of a bubble or of the composer are cut.
    public enum CornerStyle: Equatable, Sendable {
        /// Smooth arcs, from the shape's corner radii. The default.
        case rounded
        /// Square steps, like pixel art: `steps` steps of `size` points each. The
        /// corner radii are not used.
        case stepped(steps: Int, size: CGFloat)
    }

    /// A solid copy of the shape behind it, moved by `offset` and not blurred.
    public struct HardShadow: Equatable, Sendable {
        public var color: AdaptiveColor
        public var offset: CGSize

        public init(color: AdaptiveColor, offset: CGSize = CGSize(width: 0, height: 4)) {
            self.color = color
            self.offset = offset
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
        /// How the corners are cut. `.rounded` uses `cornerRadii`.
        public var cornerStyle: CornerStyle
        /// A solid shadow behind the bubble. `nil` draws none.
        public var hardShadow: HardShadow?

        public init(
            foreground: AdaptiveColor,
            background: AdaptiveColor,
            border: AdaptiveColor? = nil,
            borderWidth: CGFloat = 1,
            font: Font = .system(size: 16),
            padding: EdgeInsets = EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10),
            cornerRadii: CornerRadii = CornerRadii(10),
            minimumOppositeSpacing: CGFloat? = nil,
            cornerStyle: CornerStyle = .rounded,
            hardShadow: HardShadow? = nil
        ) {
            self.foreground = foreground
            self.background = background
            self.border = border
            self.borderWidth = borderWidth
            self.font = font
            self.padding = padding
            self.cornerRadii = cornerRadii
            self.minimumOppositeSpacing = minimumOppositeSpacing
            self.cornerStyle = cornerStyle
            self.hardShadow = hardShadow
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
        /// How the field's corners are cut. `.rounded` uses `cornerRadius`. With
        /// `.stepped`, Send and Stop are drawn as stepped tiles to match.
        public var cornerStyle: CornerStyle
        /// A solid shadow behind the field, in place of the soft one. `nil` keeps the soft one.
        public var hardShadow: HardShadow?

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
            cornerStyle: CornerStyle = .rounded,
            hardShadow: HardShadow? = nil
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
            self.cornerStyle = cornerStyle
            self.hardShadow = hardShadow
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

private struct ChatHiddenToolCallNamesKey: EnvironmentKey {
    static let defaultValue: Set<String> = []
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
        environment(\.chatMessageAvatar, avatar)
    }

    /// Leaves tool calls with these names out of the message rows, for calls the host
    /// presents itself (for example in `supplementaryContent`). Nothing is hidden by default.
    public func chatHidesToolCalls(named names: Set<String>) -> some View {
        environment(\.chatHiddenToolCallNames, names)
    }
}

// MARK: - Drawing

/// A rectangle whose corners are cut in square steps.
///
/// With two steps of three points, each corner loses a 6-point square, taken away
/// as a 2×2 staircase. Insetting moves every edge in, so `strokeBorder` stays inside.
public struct SteppedRectangle: InsettableShape {
    public var steps: Int
    public var stepSize: CGFloat
    var inset: CGFloat = 0

    public init(steps: Int, stepSize: CGFloat) {
        self.steps = max(0, steps)
        self.stepSize = max(0, stepSize)
    }

    public func path(in rect: CGRect) -> Path {
        let rect = rect.insetBy(dx: inset, dy: inset)
        // Never cut away more than half of the shorter side.
        let limit = min(rect.width, rect.height) / 2
        let count = CGFloat(steps)
        let step = count > 0 ? min(stepSize, limit / count) : 0
        guard step > 0, rect.width > 0, rect.height > 0 else { return Path(rect) }
        let cut = step * count
        var path = Path()
        // Top edge, then each corner's staircase, clockwise.
        path.move(to: CGPoint(x: rect.minX + cut, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - cut, y: rect.minY))
        for index in 1...steps {
            let k = CGFloat(index)
            path.addLine(to: CGPoint(x: rect.maxX - cut + step * (k - 1), y: rect.minY + step * k))
            path.addLine(to: CGPoint(x: rect.maxX - cut + step * k, y: rect.minY + step * k))
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - cut))
        for index in 1...steps {
            let k = CGFloat(index)
            path.addLine(to: CGPoint(x: rect.maxX - step * k, y: rect.maxY - cut + step * (k - 1)))
            path.addLine(to: CGPoint(x: rect.maxX - step * k, y: rect.maxY - cut + step * k))
        }
        path.addLine(to: CGPoint(x: rect.minX + cut, y: rect.maxY))
        for index in 1...steps {
            let k = CGFloat(index)
            path.addLine(to: CGPoint(x: rect.minX + cut - step * (k - 1), y: rect.maxY - step * k))
            path.addLine(to: CGPoint(x: rect.minX + cut - step * k, y: rect.maxY - step * k))
        }
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + cut))
        for index in 1...steps {
            let k = CGFloat(index)
            path.addLine(to: CGPoint(x: rect.minX + step * k, y: rect.minY + cut - step * (k - 1)))
            path.addLine(to: CGPoint(x: rect.minX + step * k, y: rect.minY + cut - step * k))
        }
        path.closeSubpath()
        return path
    }

    public func inset(by amount: CGFloat) -> SteppedRectangle {
        var shape = self
        shape.inset += amount
        return shape
    }
}

extension View {
    /// Clips to the bubble's corners and draws its border and hard shadow.
    ///
    /// With the default corner style and no hard shadow this takes the path ChatUI
    /// has always used, so the default look does not move.
    @ViewBuilder
    func chatBubbleShape(_ bubble: ChatUIStyle.Bubble, colorScheme: ColorScheme) -> some View {
        if case .stepped(let steps, let size) = bubble.cornerStyle {
            let shape = SteppedRectangle(steps: steps, stepSize: size)
            clipShape(shape)
                .overlay {
                    if let border = bubble.border {
                        shape.strokeBorder(border.resolve(in: colorScheme), lineWidth: bubble.borderWidth)
                    }
                }
                .chatHardShadow(bubble.hardShadow, shape: shape, colorScheme: colorScheme)
        } else if let radius = bubble.cornerRadii.uniform {
            cornerRadius(radius)
                .overlay {
                    if let border = bubble.border {
                        RoundedRectangle(cornerRadius: radius)
                            .strokeBorder(border.resolve(in: colorScheme), lineWidth: bubble.borderWidth)
                    }
                }
                .chatHardShadow(bubble.hardShadow, shape: RoundedRectangle(cornerRadius: radius), colorScheme: colorScheme)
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
                .chatHardShadow(bubble.hardShadow, shape: shape, colorScheme: colorScheme)
        }
    }

    /// Draws a solid copy of `shape` behind the view, and leaves room for it so the
    /// next row does not sit on the shadow. Without a shadow the view is unchanged.
    @ViewBuilder
    func chatHardShadow<S: Shape>(
        _ shadow: ChatUIStyle.HardShadow?,
        shape: S,
        colorScheme: ColorScheme
    ) -> some View {
        if let shadow {
            background {
                shape
                    .fill(shadow.color.resolve(in: colorScheme))
                    .offset(shadow.offset)
            }
            .padding(.bottom, max(0, shadow.offset.height))
            .padding(.trailing, max(0, shadow.offset.width))
        } else {
            self
        }
    }

    /// Draws the composer's field background, clipped to its shape, with its shadow.
    @ViewBuilder
    func chatComposerBackground(_ composer: ChatUIStyle.Composer, colorScheme: ColorScheme) -> some View {
        if case .stepped(let steps, let size) = composer.cornerStyle {
            chatComposerFill(composer, shape: SteppedRectangle(steps: steps, stepSize: size), colorScheme: colorScheme)
        } else {
            chatComposerFill(composer, shape: RoundedRectangle(cornerRadius: composer.cornerRadius), colorScheme: colorScheme)
        }
    }

    @ViewBuilder
    private func chatComposerFill<S: Shape>(
        _ composer: ChatUIStyle.Composer,
        shape: S,
        colorScheme: ColorScheme
    ) -> some View {
        switch composer.background {
        case .color(let color):
            background(color.resolve(in: colorScheme))
                .clipShape(shape)
                .chatComposerShadow(composer.hardShadow, shape: shape, colorScheme: colorScheme)
        case .material:
            background(.regularMaterial)
                .clipShape(shape)
                .chatComposerShadow(composer.hardShadow, shape: shape, colorScheme: colorScheme)
        case .glass:
            // Glass carries its own edge and shadow.
            if #available(iOS 26.0, macOS 26.0, watchOS 26.0, *) {
                glassEffect(.regular, in: shape)
            } else {
                background(.regularMaterial)
                    .clipShape(shape)
                    .chatComposerShadow(composer.hardShadow, shape: shape, colorScheme: colorScheme)
            }
        }
    }

    /// The field's soft shadow, or the style's hard one in its place.
    @ViewBuilder
    private func chatComposerShadow<S: Shape>(
        _ shadow: ChatUIStyle.HardShadow?,
        shape: S,
        colorScheme: ColorScheme
    ) -> some View {
        if let shadow {
            background {
                shape
                    .fill(shadow.color.resolve(in: colorScheme))
                    .offset(shadow.offset)
            }
        } else {
            self.shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
        }
    }

    /// The outline of the composer's field, in its corner style.
    @ViewBuilder
    func chatComposerStroke(_ composer: ChatUIStyle.Composer, color: Color, lineWidth: CGFloat) -> some View {
        overlay {
            if case .stepped(let steps, let size) = composer.cornerStyle {
                SteppedRectangle(steps: steps, stepSize: size).strokeBorder(color, lineWidth: lineWidth)
            } else {
                RoundedRectangle(cornerRadius: composer.cornerRadius).stroke(color, lineWidth: lineWidth)
            }
        }
    }
}
