import MapLibre
#if MapLibreDeveloper
    import Mockable
#endif

#if MapLibreDeveloper
    @Mockable
#endif
/// Keeps the SwiftUI annotation views on a map in sync with the annotations a view provides.
protocol AnnotationCoordinating: AnyObject {
    /// Adds, moves and removes the annotation points so they match `annotations`.
    @MainActor func updateAnnotations(_ annotations: [MapViewAnnotation], mapView: MLNMapViewRepresentable)

    /// Returns the view for one of the annotation points this coordinator created.
    @MainActor func mapView(
        _ mapView: MLNMapViewRepresentable,
        viewFor annotation: MLNAnnotation
    ) -> MLNAnnotationView?

    /// Drops the state of a map view that is going away.
    @MainActor func mapWasRemoved()
}

/// Owns the points and views that render ``MapViewAnnotation`` content.
///
/// Views stay on the map while their identity persists. Content is only rendered again
/// when `contentKey` changes, so moving an annotation does not re-measure its content.
@MainActor
final class AnnotationCoordinator: AnnotationCoordinating {
    /// Reuse identifier of every view this coordinator creates.
    private static let reuseIdentifier = "swiftui-annotation"

    /// The point currently on the map for every annotation identity.
    private var points: [AnyHashable: SwiftUIAnnotationPoint] = [:]

    func updateAnnotations(_ annotations: [MapViewAnnotation], mapView: MLNMapViewRepresentable) {
        var seen = Set<AnyHashable>()
        var added: [MLNAnnotation] = []
        for annotation in annotations {
            seen.insert(annotation.id)
            if let point = points[annotation.id] {
                if point.coordinate.latitude != annotation.coordinate.latitude
                    || point.coordinate.longitude != annotation.coordinate.longitude
                {
                    point.coordinate = annotation.coordinate
                }
                // Keep the stored state current even when only the coordinate or the anchor
                // changed: a view is configured from `point.annotation` when it is reused.
                if point.annotation.zIndex != annotation.zIndex,
                   let view = mapView.view(for: point) as? SwiftUIAnnotationView
                {
                    view.layer.zPosition = CGFloat(annotation.zIndex)
                }
                point.annotation = annotation
                if point.renderedContentKey != annotation.contentKey,
                   let view = mapView.view(for: point) as? SwiftUIAnnotationView
                {
                    view.configure(with: annotation)
                    point.renderedContentKey = annotation.contentKey
                }
            } else {
                let point = SwiftUIAnnotationPoint(annotation)
                points[annotation.id] = point
                added.append(point)
            }
        }
        // Drop removed points before the map adds new ones so identities stay unique.
        let removed = points.filter { !seen.contains($0.key) }
        guard !removed.isEmpty || !added.isEmpty else { return }
        points = points.filter { seen.contains($0.key) }
        if !removed.isEmpty {
            mapView.removeAnnotations(Array(removed.values))
        }
        if !added.isEmpty {
            mapView.addAnnotations(added)
        }
    }

    func mapView(
        _ mapView: MLNMapViewRepresentable,
        viewFor annotation: MLNAnnotation
    ) -> MLNAnnotationView? {
        guard let point = annotation as? SwiftUIAnnotationPoint else { return nil }
        let reusedView = mapView.dequeueReusableAnnotationView(withIdentifier: Self.reuseIdentifier)
        let view = reusedView as? SwiftUIAnnotationView
            ?? SwiftUIAnnotationView(annotation: annotation, reuseIdentifier: Self.reuseIdentifier)
        view.annotation = annotation
        view.configure(with: point.annotation)
        point.renderedContentKey = point.annotation.contentKey
        return view
    }

    func mapWasRemoved() {
        // The points lived on the old map view. A new map view needs them again,
        // so forget them and let the next update add them.
        points.removeAll()
    }
}
