//
//  ZoomableScrollView.swift
//  Casual Tournament
//

import SwiftUI

/// A gesture-driven zoom/pan portal onto an arbitrarily large piece of content — used in
/// place of `ScrollView`, which doesn't support free scaling of its content's own size.
///
/// Content is explicitly anchored top-leading via `ZStack(alignment: .topLeading)` and
/// `scaleEffect(_:anchor: .topLeading)`, with `steadyStateOffset` always meaning "how far
/// the content's own top-left corner has moved from the container's top-left corner." Do
/// not go back to `.frame(maxWidth: .infinity, maxHeight: .infinity)` to center content —
/// that modifier only centers a child *smaller* than the available space; for a child
/// bigger than the container on an axis (the normal case here, since the canvas is nearly
/// always wider than the screen, and taller than it too once the competitor count grows),
/// it has no effect and the child silently falls back to top-leading placement instead.
/// That mismatch — clamp math assuming centering, rendering using top-leading — is what
/// caused scrolled-to-the-edge content to stop short of the true edge in the past.
///
/// The pan/zoom gestures are attached with `.simultaneousGesture`, not `.gesture` — a
/// plain `.gesture` on this container would recognize exclusively and swallow touches
/// before they ever reach a `BracketSlotView`'s `onTapGesture` nested inside `content()`,
/// silently breaking slot taps.
struct ZoomableScrollView<Content: View>: View {
    /// The content's natural (unscaled) size — required to clamp panning correctly.
    let contentSize: CGSize
    let minScale: CGFloat
    let maxScale: CGFloat
    let content: () -> Content

    @State private var scale: CGFloat = 1
    @State private var previousMagnification: CGFloat = 1
    @State private var steadyStateOffset: CGSize = .zero
    @State private var gestureOffset: CGSize = .zero
    @State private var hasCentered = false
    /// The content point (in the content's own unscaled coordinate space) sitting under
    /// the pinch gesture's anchor — captured once when a magnify gesture begins, then
    /// held fixed for its duration so that point can be re-anchored at every scale.
    @State private var magnifyAnchor: CGPoint = .zero
    @State private var isMagnifying = false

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
            let containerSize = proxy.size
            let combinedOffset = CGSize(
                width: steadyStateOffset.width + gestureOffset.width,
                height: steadyStateOffset.height + gestureOffset.height
            )

            ZStack(alignment: .topLeading) {
                content()
                    .scaleEffect(scale, anchor: .topLeading)
                    .offset(combinedOffset)
            }
            .frame(width: containerSize.width, height: containerSize.height, alignment: .topLeading)
            .contentShape(Rectangle())
            .simultaneousGesture(dragGesture(containerSize: containerSize))
            .simultaneousGesture(magnifyGesture(containerSize: containerSize))
            .onAppear {
                guard hasCentered == false else { return }
                hasCentered = true
                steadyStateOffset = centeredOffset(containerSize: containerSize)
            }
            .onChange(of: contentSize) {
                steadyStateOffset = clamped(steadyStateOffset, containerSize: containerSize)
            }
        }
        .clipped()
    }

    private func dragGesture(containerSize: CGSize) -> some Gesture {
        DragGesture()
            .onChanged { value in
                let candidate = CGSize(
                    width: steadyStateOffset.width + value.translation.width,
                    height: steadyStateOffset.height + value.translation.height
                )
                let clampedCandidate = clamped(candidate, containerSize: containerSize)
                gestureOffset = CGSize(
                    width: clampedCandidate.width - steadyStateOffset.width,
                    height: clampedCandidate.height - steadyStateOffset.height
                )
            }
            .onEnded { value in
                let candidate = CGSize(
                    width: steadyStateOffset.width + value.translation.width,
                    height: steadyStateOffset.height + value.translation.height
                )
                steadyStateOffset = clamped(candidate, containerSize: containerSize)
                gestureOffset = .zero
            }
    }

    private func magnifyGesture(containerSize: CGSize) -> some Gesture {
        MagnifyGesture()
            .onChanged { value in
                if isMagnifying == false {
                    isMagnifying = true
                    // value.startLocation is fixed for the whole gesture — the point,
                    // in this view's local coordinates, the pinch is centered on.
                    // Converting it into content space once, up front, is what lets us
                    // re-derive the offset needed to keep that exact content point under
                    // the fingers at every subsequent scale.
                    magnifyAnchor = CGPoint(
                        x: (value.startLocation.x - steadyStateOffset.width) / scale,
                        y: (value.startLocation.y - steadyStateOffset.height) / scale
                    )
                }

                let delta = value.magnification / previousMagnification
                let newScale = min(max(scale * delta, minScale), maxScale)
                previousMagnification = value.magnification

                // Solving combinedOffset + magnifyAnchor * newScale == value.startLocation
                // for combinedOffset keeps magnifyAnchor pinned under the gesture.
                let anchoredOffset = CGSize(
                    width: value.startLocation.x - magnifyAnchor.x * newScale,
                    height: value.startLocation.y - magnifyAnchor.y * newScale
                )

                scale = newScale
                steadyStateOffset = clamped(anchoredOffset, containerSize: containerSize)
            }
            .onEnded { _ in
                previousMagnification = 1
                isMagnifying = false
                steadyStateOffset = clamped(steadyStateOffset, containerSize: containerSize)
            }
    }

    /// Centers content in the viewport on first appearance — purely cosmetic, not used
    /// for clamping (which always reasons from the top-leading anchor).
    private func centeredOffset(containerSize: CGSize) -> CGSize {
        CGSize(
            width: (containerSize.width - contentSize.width * scale) / 2,
            height: (containerSize.height - contentSize.height * scale) / 2
        )
    }

    /// Clamps the content's top-leading offset so it can slide until either edge is flush
    /// with the viewport, and no further — whether the content is bigger or smaller than
    /// the viewport on that axis.
    private func clamped(_ offset: CGSize, containerSize: CGSize) -> CGSize {
        func clampAxis(_ value: CGFloat, scaledExtent: CGFloat, containerExtent: CGFloat) -> CGFloat {
            let extra = containerExtent - scaledExtent
            return min(max(value, min(0, extra)), max(0, extra))
        }
        return CGSize(
            width: clampAxis(offset.width, scaledExtent: contentSize.width * scale, containerExtent: containerSize.width),
            height: clampAxis(offset.height, scaledExtent: contentSize.height * scale, containerExtent: containerSize.height)
        )
    }
}
