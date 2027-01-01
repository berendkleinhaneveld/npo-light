//
//  RestingFocus.swift
//  NPO light
//

import Foundation
import Observation

/// The episode focus has come to rest on, as opposed to one it is passing.
///
/// Focus flung down a season crosses a row every few frames. Each row used to
/// ask for its preview image, and an image that was asked for is fetched and
/// decoded whether or not anything still wants it: a swipe over thirty
/// episodes was thirty images on their way at once, taking the processor from
/// the scrolling they were started by. An image is asked for once focus has
/// stayed on its episode this long (NFR-PERF-05).
@MainActor
@Observable
final class RestingFocus {
    /// Longer than focus stays on a row it is passing, and short enough that
    /// a single step does not seem to wait.
    static let rest = Duration.milliseconds(200)

    /// The episode focus stayed on.
    private(set) var rested: EpisodeID?

    /// The wait for focus to stay where it is, while it is under way.
    private(set) var pending: Task<Void, Never>?

    private let clock: any Clocking

    init(clock: any Clocking) {
        self.clock = clock
    }

    /// Focus came to `episode`.
    func move(to episode: EpisodeID) {
        pending?.cancel()
        guard episode != rested else {
            pending = nil
            return
        }
        pending = Task {
            do {
                try await self.clock.wait(for: Self.rest)
            } catch {
                return
            }
            // Focus moved on while this waited.
            guard !Task.isCancelled else { return }
            self.rested = episode
        }
    }
}
