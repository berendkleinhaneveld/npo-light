//
//  ArtworkView.swift
//  NPO light
//

import SwiftUI

extension EnvironmentValues {
    /// Where views get NPO's images. Set once, in `NPOLightApp` (ADR 0017).
    @Entry var artwork: any ArtworkProviding = NoArtwork()
}

/// An image from NPO, filling whatever frame it is given. It may be missing,
/// or not have arrived: a placeholder then, never an empty space
/// (FR-CONTENT-01).
struct ArtworkView: View {
    let url: URL?
    var size = ArtworkSize.tile

    /// Whether an image that is not in memory is asked for. A view that is
    /// only passed says no, and draws what is there (see `RestingFocus`).
    var asks = true

    @Environment(\.artwork) private var artwork
    @State private var loaded: Loaded?

    /// An image and the address it belongs to, so that a view reused for
    /// another item never shows the previous one's picture.
    private struct Loaded {
        let url: URL
        let image: CGImage
    }

    /// What the view loads for: another address, or the leave to ask.
    private struct Request: Hashable {
        let url: URL?
        let asks: Bool
    }

    var body: some View {
        // The frame decides the size and the image fills it: an overlay takes
        // the size it is offered, where the image alone would take its own.
        Color.clear
            .overlay { content }
            .clipped()
            .task(id: Request(url: url, asks: asks)) { await load() }
            .accessibilityHidden(true)
    }

    @ViewBuilder private var content: some View {
        if let image {
            Image(decorative: image, scale: 1)
                .resizable()
                .scaledToFill()
        } else {
            ZStack {
                Rectangle().fill(.quaternary)
                Image(systemName: "tv")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// What is in memory is drawn in the first frame, without a task.
    private var image: CGImage? {
        guard let url else { return nil }
        if let loaded, loaded.url == url { return loaded.image }
        return artwork.cached(url, size: size)
    }

    private func load() async {
        guard asks, let url, image == nil else { return }
        // A failure leaves the placeholder, and the loader has logged it.
        // An image that arrived is kept even when this task was called off
        // meanwhile: it carries its address, so it is only ever drawn for
        // the item it belongs to, and a tile that was laid out again while
        // its image was on the way would otherwise stay empty.
        guard let image = try? await artwork.image(at: url, size: size) else { return }
        loaded = Loaded(url: url, image: image)
    }
}

#if DEBUG
#Preview("Artwork") {
    ArtworkView(url: nil)
        .frame(width: 320, height: 180)
}
#endif
