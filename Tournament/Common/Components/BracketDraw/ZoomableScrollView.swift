//
//  ZoomableScrollView.swift
//  Casual Tournament
//

import SwiftUI

/// A gesture-driven zoom/pan portal onto an arbitrarily large piece of content — used in
/// place of `ScrollView`, which doesn't support free scaling of its content's own size.
struct ZoomableScrollView<Content: View>: View {
    /// The content's natural (unscaled) size — required to clamp panning correctly.
    /// Without this, any content taller/wider than roughly 2x the viewport could be
    /// dragged to its edge mid-gesture but would snap back once released, because the
    /// clamp bound had no relation to how big the content actually was.
    let contentSize: CGSize
    let minScale: CGFloat
    let maxScale: CGFloat
    let content: () -> Content

    @State private var scale: CGFloat = 1
    @State private var previousMagnification: CGFloat = 1
    @State private var steadyStateOffset: CGSize = .zero
    @State private var gestureOffset: CGSize = .zero

    init(
        contentSize: CGSize,
        minScale: CGFloat = 0.25,
        maxScale: CGFloat = 3,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.contentSize = contentSize
        self.minScale = minScale
        self.maxScale = maxScale
        self.content = content
    }

    var body: some View {
        GeometryReader { proxy in
            // Measurement only, to keep panning within reach of the viewport — not used for layout.
            let containerSize = proxy.size
            let combinedOffset = CGSize(
                width: steadyStateOffset.width + gestureOffset.width,
                height: steadyStateOffset.height + gestureOffset.height
            )

            content()
                .scaleEffect(scale)
                .offset(combinedOffset)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(dragGesture(containerSize: containerSize))
                .gesture(magnifyGesture(containerSize: containerSize))
                .onChange(of: contentSize) {
                    steadyStateOffset = clamped(steadyStateOffset, containerSize: containerSize)
                }
        }
        .clipped()
    }

    private func dragGesture(containerSize: CGSize) -> some Gesture {
        DragGesture()
            .onChanged { value in
                gestureOffset = value.translation
            }
            .onEnded { value in
                steadyStateOffset.width += value.translation.width
                steadyStateOffset.height += value.translation.height
                gestureOffset = .zero
                steadyStateOffset = clamped(steadyStateOffset, containerSize: containerSize)
            }
    }

    private func magnifyGesture(containerSize: CGSize) -> some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let delta = value.magnification / previousMagnification
                scale = min(max(scale * delta, minScale), maxScale)
                previousMagnification = value.magnification
            }
            .onEnded { _ in
                previousMagnification = 1
                steadyStateOffset = clamped(steadyStateOffset, containerSize: containerSize)
            }
    }

    /// Clamps so the content's farthest edge can reach the viewport's edge and stop
    /// there — never further, but never short of it either — using the content's actual
    /// scaled size rather than a fixed guess.
    private func clamped(_ offset: CGSize, containerSize: CGSize) -> CGSize {
        func clampAxis(_ value: CGFloat, scaledExtent: CGFloat, containerExtent: CGFloat) -> CGFloat {
            guard scaledExtent > containerExtent else { return 0 }
            let bound = (scaledExtent - containerExtent) / 2
            return min(max(value, -bound), bound)
        }
        return CGSize(
            width: clampAxis(offset.width, scaledExtent: contentSize.width * scale, containerExtent: containerSize.width),
            height: clampAxis(offset.height, scaledExtent: contentSize.height * scale, containerExtent: containerSize.height)
        )
    }
}
