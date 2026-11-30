import SwiftUI

#if swift(>=6.2)
    private struct MapAnnotationListKey: @MainActor EnvironmentKey {
        @MainActor static let defaultValue: [MapViewAnnotation] = []
    }
#else
    private struct MapAnnotationListKey: EnvironmentKey {
        nonisolated(unsafe) static let defaultValue: [MapViewAnnotation] = []
    }
#endif

@MainActor
extension EnvironmentValues {
    var mapAnnotations: [MapViewAnnotation] {
        get { self[MapAnnotationListKey.self] }
        set { self[MapAnnotationListKey.self] = newValue }
    }
}

private struct MapAnnotationsViewModifier: ViewModifier {
    let annotations: [MapViewAnnotation]

    func body(content: Content) -> some View {
        content.environment(\.mapAnnotations, annotations)
    }
}

@MainActor
public extension View {
    /// Pins SwiftUI views to coordinates. The map positions and moves them with the camera,
    /// like MapKit's `Annotation`, instead of drawing them as symbols or overlaying them in
    /// SwiftUI (which follows one frame late).
    ///
    /// ```swift
    /// MapView(styleURL: styleURL, camera: $camera)
    ///     .mapAnnotations(clusters.map { cluster in
    ///         MapViewAnnotation(id: cluster.id, coordinate: cluster.coordinate,
    ///                       contentKey: cluster.count) {
    ///             ClusterBadge(count: cluster.count)
    ///         }
    ///     })
    /// ```
    ///
    /// - Parameter annotations: The annotations to show. Order does not matter; annotations
    ///   missing from the list are removed.
    /// - Returns: The modified view hierarchy.
    func mapAnnotations(_ annotations: [MapViewAnnotation]) -> some View {
        modifier(MapAnnotationsViewModifier(annotations: annotations))
    }
}
