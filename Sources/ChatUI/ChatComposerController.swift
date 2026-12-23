//
//  ChatComposerController.swift
//  ChatUI
//

import Combine
import SwiftUI

/// A request from the response in flight for something the person types.
///
/// While one is set on a ``ChatComposerController``, the composer offers Send during a
/// response. Submitting hands the text to ``submit`` instead of starting a new send, and
/// the response carries on. Clear it once it is answered.
public struct ChatPendingInput: Identifiable {
    /// Identifies the request, so a host can tell one from the next.
    public let id: String
    /// Placeholder for the prompt field while the request is open. `nil` keeps the style's.
    public let placeholder: String?
    /// Receives the submitted text. Called once per submission, on the main actor.
    public let submit: @MainActor (String) -> Void

    public init(id: String, placeholder: String? = nil, submit: @escaping @MainActor (String) -> Void) {
        self.id = id
        self.placeholder = placeholder
        self.submit = submit
    }
}

/// Lets views outside the composer drive it: send a prompt as if the person typed it, see
/// whether a send is in flight, and route typed text to a response that is waiting on the person.
///
/// Create one, hand it to ``ChatView``, and keep it for as long as you show that chat. Without
/// one, ``ChatView`` behaves as it always has.
///
/// Keeping one across rebuilds of the `ChatView` (for example `.id(conversationID)` changing
/// when a new conversation gets its id on the first send) also keeps the send in flight: the
/// new composer takes it over, with its Stop button and busy state.
@MainActor
public final class ChatComposerController: ObservableObject {
    /// Whether a send is establishing, streaming or stopping.
    @Published public private(set) var isSending = false

    /// An open request for typed input from the response in flight, or `nil`.
    @Published public var pendingInput: ChatPendingInput? {
        didSet { composer?.pendingInput = pendingInput }
    }

    private weak var composer: MessageComposerView.ViewModel?
    private var sendStateObservation: AnyCancellable?

    public init() {}

    /// Sends `text` as a new prompt, exactly as if the person typed it and tapped Send.
    ///
    /// Leaves any draft in the prompt field alone.
    ///
    /// - Returns: `false` when nothing was sent: the text is blank, a send is already in
    ///   flight, or the controller is not attached to a chat yet.
    @discardableResult
    public func send(_ text: String) -> Bool {
        composer?.startSending(text) != nil
    }

    /// Binds this controller to the composer a ``ChatView`` shows. A send still in flight on
    /// the composer it replaces moves to the new one.
    func attach(_ composer: MessageComposerView.ViewModel) {
        guard self.composer !== composer else { return }
        if let previous = self.composer {
            composer.adoptSend(from: previous)
        }
        self.composer = composer
        composer.pendingInput = pendingInput
        sendStateObservation = composer.$sendState
            .map { $0 != .idle }
            .removeDuplicates()
            .sink { [weak self] sending in self?.isSending = sending }
    }
}
