//
//  RestingFocusTests.swift
//  NPO lightTests
//

import Foundation
import Testing
@testable import NPO_light

@MainActor
struct RestingFocusTests {
    private func loaded(_ clock: TestClock) async -> (model: SeriesDetailModel, episodes: [Playable]) {
        let model = SeriesDetailModel(summary: StubCatalogue.results.series[0],
                                      catalogue: StubCatalogue(),
                                      pins: ScriptedPins(),
                                      watched: .scripted(),
                                      clock: clock,
                                      mode: .normal)
        await model.load()
        await model.pending?.value
        return (model, StubCatalogue.episodes(of: StubCatalogue.seasons[0].id))
    }

    @Test("FR-CONTENT-08: the episode a season opens on is previewed with its image")
    func openingEpisodeAsksForItsImage() async {
        let (model, episodes) = await loaded(TestClock())

        #expect(model.previewed == episodes[0])
        #expect(model.previewAsksForImage)
    }

    @Test("FR-CONTENT-08: an episode's image is asked for once focus has stayed on it")
    func imageWaitsForFocusToRest() async {
        let clock = TestClock()
        let (model, episodes) = await loaded(clock)

        model.focus(episodes[1].id)

        // The words follow focus at once; the image does not.
        #expect(model.previewed == episodes[1])
        #expect(!model.previewAsksForImage)

        await model.resting.pending?.value
        #expect(model.previewAsksForImage)
        #expect(clock.waits == [RestingFocus.rest])
    }

    @Test("NFR-PERF-05: an episode focus only passes asks for no image")
    func passedEpisodeAsksForNothing() async {
        let clock = TestClock()
        let (model, episodes) = await loaded(clock)

        model.focus(episodes[0].id)
        let passing = model.resting.pending
        model.focus(episodes[1].id)
        await passing?.value
        await model.resting.pending?.value

        // One wait ran to its end, not two: the first was called off, and
        // its episode was never the one at rest.
        #expect(clock.waits == [RestingFocus.rest])
        #expect(model.resting.rested == episodes[1].id)
        #expect(model.previewAsksForImage)
    }

    @Test("FR-CONTENT-08: coming back to the episode focus rested on shows its image without a wait")
    func restedEpisodeDoesNotWaitAgain() async {
        let clock = TestClock()
        let (model, episodes) = await loaded(clock)
        model.focus(episodes[1].id)
        await model.resting.pending?.value

        model.focus(episodes[1].id)

        #expect(model.resting.pending == nil)
        #expect(model.previewAsksForImage)
        #expect(clock.waits == [RestingFocus.rest])
    }
}
