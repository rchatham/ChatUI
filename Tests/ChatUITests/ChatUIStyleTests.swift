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

    @Test func defaultsDrawRoundedCornersAndNoHardShadow() {
        let style = ChatUIStyle.default
        for bubble in [style.user, style.assistant, style.agentEvent] {
            #expect(bubble.cornerStyle == .rounded)
            #expect(bubble.hardShadow == nil)
        }
        #expect(style.composer.cornerStyle == .rounded)
        #expect(style.composer.hardShadow == nil)
        // A style built without naming the new parts gets the same defaults.
        let plain = ChatUIStyle.Bubble(foreground: AdaptiveColor(.black), background: AdaptiveColor(.white))
        #expect(plain.cornerStyle == .rounded)
        #expect(plain.hardShadow == nil)
        #expect(ChatUIStyle.Composer().cornerStyle == .rounded)
        #expect(ChatUIStyle.Composer().hardShadow == nil)
    }

    @Test func hardShadowFallsStraightDownByDefault() {
        let shadow = ChatUIStyle.HardShadow(color: AdaptiveColor(.black))
        #expect(shadow.offset == CGSize(width: 0, height: 4))
    }

    @Test func steppedRectangleCutsEachCornerInSquareSteps() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 40)
        let path = SteppedRectangle(steps: 2, stepSize: 3).path(in: rect)
        // The shape keeps the full width and height, and loses a 6-point corner.
        #expect(path.boundingRect == rect)
        #expect(!path.contains(CGPoint(x: 1, y: 1)))
        #expect(!path.contains(CGPoint(x: 4, y: 2)))
        #expect(!path.contains(CGPoint(x: 2, y: 4)))
        #expect(path.contains(CGPoint(x: 4, y: 4)))
        #expect(path.contains(CGPoint(x: 7, y: 1)))
        #expect(path.contains(CGPoint(x: 1, y: 7)))
        #expect(!path.contains(CGPoint(x: 99, y: 39)))
        #expect(path.contains(CGPoint(x: 50, y: 20)))
    }

    @Test func steppedRectangleNeverCutsPastHalfTheShorterSide() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 8)
        let path = SteppedRectangle(steps: 2, stepSize: 3).path(in: rect)
        #expect(path.boundingRect == rect)
        #expect(path.contains(CGPoint(x: 50, y: 4)))
        // No steps, or no size, is a plain rectangle.
        #expect(SteppedRectangle(steps: 0, stepSize: 3).path(in: rect).contains(CGPoint(x: 0.5, y: 0.5)))
    }

    // MARK: - Renders for review

    @Test func renderSteppedStyleLight() throws {
        try StyleSnapshot.render(steppedChat, name: "stepped-light", colorScheme: .light)
    }

    @Test func renderSteppedStyleDark() throws {
        try StyleSnapshot.render(steppedChat, name: "stepped-dark", colorScheme: .dark)
    }

    /// The sample chat with stepped corners, an outline and a hard shadow on every
    /// bubble and on the composer.
    private var steppedChat: some View {
        let ink = AdaptiveColor(light: Color(white: 0.1), dark: Color(white: 0.04))
        let corners = ChatUIStyle.CornerStyle.stepped(steps: 2, size: 3)
        let shadow = ChatUIStyle.HardShadow(color: ink)

        var style = ChatUIStyle.default
        style.user = .init(
            foreground: AdaptiveColor(Color(white: 0.1)),
            background: AdaptiveColor(.yellow),
            border: ink,
            borderWidth: 3,
            padding: EdgeInsets(top: 10, leading: 14, bottom: 10, trailing: 14),
            cornerStyle: corners,
            hardShadow: shadow
        )
        style.assistant = .init(
            foreground: AdaptiveColor(light: Color(white: 0.1), dark: .white),
            background: AdaptiveColor(light: .white, dark: Color(white: 0.25)),
            border: ink,
            borderWidth: 3,
            padding: EdgeInsets(top: 10, leading: 14, bottom: 10, trailing: 14),
            cornerStyle: corners,
            hardShadow: shadow
        )
        style.agentEvent = .init(
            foreground: AdaptiveColor(Color(white: 0.1)),
            background: AdaptiveColor(.mint),
            border: ink,
            borderWidth: 3,
            cornerStyle: corners,
            hardShadow: shadow
        )
        style.transcript.messageSpacing = 12
        style.composer.background = .color(AdaptiveColor(light: .white, dark: Color(white: 0.25)))
        style.composer.stroke = ink
        style.composer.strokeWidth = 3
        style.composer.sendTint = .pink
        style.composer.sendDisabledTint = .pink
        style.composer.cornerStyle = corners
        style.composer.hardShadow = shadow
        return StyleSnapshot.sampleChat().chatUIStyle(style)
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
