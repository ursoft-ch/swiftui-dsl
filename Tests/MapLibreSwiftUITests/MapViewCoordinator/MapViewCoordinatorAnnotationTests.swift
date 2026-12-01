import CoreLocation
import MapLibre
import SwiftUI
import Testing
@testable import MapLibreSwiftUI

@MainActor
struct MapViewCoordinatorAnnotationTests {
    @Test("New annotations are added")
    func addsAnnotations() {
        let (coordinator, mapView) = makeCoordinator()

        coordinator.updateAnnotations([annotation(1), annotation(2)], mapView: mapView)

        #expect(mapView.annotations?.count == 2)
        #expect(mapView.annotations?.allSatisfy { $0 is SwiftUIAnnotationPoint } == true)
    }

    @Test("A moved annotation keeps its identity and coordinate")
    func movesAnnotationInPlace() throws {
        let (coordinator, mapView) = makeCoordinator()
        coordinator.updateAnnotations([annotation(1, latitude: 1)], mapView: mapView)
        let first = try #require(mapView.annotations?.first)

        coordinator.updateAnnotations([annotation(1, latitude: 2)], mapView: mapView)

        #expect(mapView.annotations?.count == 1)
        #expect((mapView.annotations?.first as AnyObject?) === (first as AnyObject?))
        #expect(mapView.annotations?.first?.coordinate.latitude == 2)
    }

    @Test("Annotations missing from the list are removed")
    func removesAnnotations() {
        let (coordinator, mapView) = makeCoordinator()
        coordinator.updateAnnotations([annotation(1), annotation(2)], mapView: mapView)

        coordinator.updateAnnotations([annotation(2)], mapView: mapView)

        #expect(mapView.annotations?.count == 1)
        #expect((mapView.annotations?.first as? SwiftUIAnnotationPoint)?.annotation.id == AnyHashable(2))

        coordinator.updateAnnotations([], mapView: mapView)
        #expect((mapView.annotations ?? []).isEmpty)
    }

    @Test("The delegate provides a configured annotation view")
    func providesView() throws {
        let (coordinator, mapView) = makeCoordinator()
        coordinator.updateAnnotations([annotation(1)], mapView: mapView)
        let point = try #require(mapView.annotations?.first as? SwiftUIAnnotationPoint)

        let createdView = coordinator.mapView(mapView, viewFor: point)

        let view = try #require(createdView as? SwiftUIAnnotationView)
        #expect((view.annotation as AnyObject?) === point)
        #expect(view.bounds.width > 0)
        #expect(view.bounds.height > 0)
    }

    @Test("Foreign annotations don't get a SwiftUI view")
    func ignoresForeignAnnotations() {
        let (coordinator, mapView) = makeCoordinator()

        #expect(coordinator.mapView(mapView, viewFor: MLNPointAnnotation()) == nil)
    }

    @Test("A changed content key reconfigures the view that is already on the map")
    func reconfiguresAttachedView() throws {
        let mapView = ViewProvidingMapView()
        let (coordinator, _) = makeCoordinator(mapView: mapView)
        coordinator.updateAnnotations([annotation(1, size: CGSize(width: 24, height: 24))], mapView: mapView)
        let point = try #require(mapView.annotations?.first as? SwiftUIAnnotationPoint)
        let view = try #require(coordinator.mapView(mapView, viewFor: point) as? SwiftUIAnnotationView)
        mapView.provide(view, for: point)
        #expect(abs(view.bounds.width - 24) < 0.5)

        coordinator.updateAnnotations(
            [annotation(1, contentKey: "second", size: CGSize(width: 40, height: 12))],
            mapView: mapView
        )

        // The view is reused and re-hosted in place: same annotation, new content.
        #expect((mapView.annotations?.first as AnyObject?) === (point as AnyObject?))
        #expect(abs(view.bounds.width - 40) < 0.5)
        #expect(abs(view.bounds.height - 12) < 0.5)
    }

    @Test("An unchanged content key keeps the view as it is")
    func keepsViewWithoutContentChange() throws {
        let mapView = ViewProvidingMapView()
        let (coordinator, _) = makeCoordinator(mapView: mapView)
        coordinator.updateAnnotations([annotation(1)], mapView: mapView)
        let point = try #require(mapView.annotations?.first as? SwiftUIAnnotationPoint)
        let view = try #require(coordinator.mapView(mapView, viewFor: point) as? SwiftUIAnnotationView)
        mapView.provide(view, for: point)
        let hostedSize = view.bounds.size

        // Only the coordinate changes, so there is nothing to re-host.
        coordinator.updateAnnotations([annotation(1, latitude: 5)], mapView: mapView)

        #expect(view.bounds.size == hostedSize)
        #expect(point.coordinate.latitude == 5)
        #expect(point.annotation.coordinate.latitude == 5)
    }

    @Test("A changed stacking order reaches the attached view")
    func appliesStackingOrder() throws {
        let mapView = ViewProvidingMapView()
        let (coordinator, _) = makeCoordinator(mapView: mapView)
        coordinator.updateAnnotations([annotation(1)], mapView: mapView)
        let point = try #require(mapView.annotations?.first as? SwiftUIAnnotationPoint)
        let view = try #require(coordinator.mapView(mapView, viewFor: point) as? SwiftUIAnnotationView)
        mapView.provide(view, for: point)

        // The content is unchanged, only the stacking order.
        coordinator.updateAnnotations([annotation(1, zIndex: 5)], mapView: mapView)

        #expect(view.layer.zPosition == 5)
    }

    @Test("A dequeued view is reused for the next annotation")
    func reusesDequeuedView() throws {
        let mapView = ViewProvidingMapView()
        let (coordinator, _) = makeCoordinator(mapView: mapView)
        let reused = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "swiftui-annotation")
        mapView.reuse(reused)

        let point = SwiftUIAnnotationPoint(annotation(1))
        let view = try #require(coordinator.mapView(mapView, viewFor: point) as? SwiftUIAnnotationView)

        #expect(view === reused)
        #expect((view.annotation as AnyObject?) === point)
        #expect(abs(view.bounds.width - 24) < 0.5)
    }

    private func makeCoordinator(mapView: MLNMapView = MLNMapView())
        -> (MapViewCoordinator<MLNMapViewController>, MLNMapView)
    {
        let parent = MapView<MLNMapViewController>(styleURL: URL(string: "https://maplibre.org")!)
        let coordinator = MapView<MLNMapViewController>.Coordinator(
            parent: parent,
            onGesture: { _, _ in
                // No action
            },
            onViewProxyChanged: { _ in
                // No action
            },
            proxyUpdateMode: .onFinish
        )
        return (coordinator, mapView)
    }

    private func annotation(
        _ id: Int,
        latitude: Double = 0,
        contentKey: AnyHashable = 0,
        zIndex: Double = 0,
        size: CGSize = CGSize(width: 24, height: 24)
    ) -> MapViewAnnotation {
        MapViewAnnotation(id: id,
                          coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: 0),
                          contentKey: contentKey,
                          zIndex: zIndex)
        {
            Color.red.frame(width: size.width, height: size.height)
        }
    }
}

/// A map view that reports the annotation views the test provides.
///
/// MapLibre only returns a view once it has rendered the annotation,
/// which needs a window and a style.
/// Providing the view directly runs the reconfigure path without rendering.
private final class ViewProvidingMapView: MLNMapView {
    private var providedViews: [ObjectIdentifier: MLNAnnotationView] = [:]
    private var reusableView: MLNAnnotationView?

    func provide(_ view: MLNAnnotationView, for annotation: MLNAnnotation) {
        providedViews[ObjectIdentifier(annotation)] = view
    }

    func reuse(_ view: MLNAnnotationView) {
        reusableView = view
    }

    override func view(for annotation: MLNAnnotation) -> MLNAnnotationView? {
        providedViews[ObjectIdentifier(annotation)]
    }

    override func dequeueReusableAnnotationView(withIdentifier _: String) -> MLNAnnotationView? {
        defer { reusableView = nil }
        return reusableView
    }
}
