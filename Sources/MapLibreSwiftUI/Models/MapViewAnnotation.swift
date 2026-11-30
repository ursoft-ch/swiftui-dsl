import MapLibre
import SwiftUI

/// SwiftUI content anchored to a coordinate, positioned by the map itself.
///
/// The equivalent of MapKit's `Annotation`: the map hosts the view and moves it with
/// the camera, so it does not lag behind while panning or zooming. Views are reused
/// for annotations that leave the viewport.
///
/// Use it through the ``SwiftUI/View/mapAnnotations(_:)`` modifier.
public struct MapViewAnnotation: Identifiable {
    /// Where the view sits relative to its coordinate.
    public enum Anchor: Hashable, Sendable {
        /// The view's center is on the coordinate.
        case center
        /// The view's bottom edge is on the coordinate (pins, speech bubbles).
        case bottom
    }

    /// Stable identity. Keep it stable while the annotation stays the same so its view
    /// is reused instead of recreated (cluster ids, trail ids, ...).
    public let id: AnyHashable
    /// Position of the annotation.
    public var coordinate: CLLocationCoordinate2D
    /// Where the view sits relative to `coordinate`.
    public var anchor: Anchor
    /// Whether the view receives touches itself. Off, touches reach the map (tap gestures,
    /// hit testing by the caller); on, buttons inside the content work, but taps on the
    /// annotation no longer reach the map.
    public var allowsHitTesting: Bool
    /// Changes whenever the rendered content changes. The view is reconfigured only when
    /// the id or the key changes, so a stable id with a stable key avoids redraws.
    public var contentKey: AnyHashable
    /// The SwiftUI content, rendered into the annotation view.
    public var content: @MainActor () -> AnyView

    public init<ID: Hashable>(
        id: ID,
        coordinate: CLLocationCoordinate2D,
        anchor: Anchor = .center,
        allowsHitTesting: Bool = false,
        contentKey: AnyHashable = 0,
        @ViewBuilder content: @escaping @MainActor () -> some View
    ) {
        self.id = AnyHashable(id)
        self.coordinate = coordinate
        self.anchor = anchor
        self.allowsHitTesting = allowsHitTesting
        self.contentKey = contentKey
        self.content = { AnyView(content()) }
    }
}
