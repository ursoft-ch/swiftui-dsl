import CoreLocation
import MapLibre
import Mockable
import SwiftUI
import Testing
@testable import MapLibreSwiftUI

@MainActor
struct AnnotationCoordinatorTests {
    // Views are optional returns: unstubbed lookups answer `nil` like a map without a view.
    let map = MockMLNMapViewRepresentable(policy: [.relaxedVoid, .relaxedOptional])
    let coordinator = AnnotationCoordinator()

    // MARK: Adding

    @Test("A new annotation is added to the map")
    func addsAnnotation() {
        coordinator.updateAnnotations([annotation(1)], mapView: map)

        verify(map).addAnnotations(.matching { $0.count == 1 }).called(1)
        verify(map).removeAnnotations(.any).called(0)
    }

    @Test("Every annotation of a new list is added in one call")
    func addsEveryAnnotation() {
        coordinator.updateAnnotations([annotation(1), annotation(2)], mapView: map)

        verify(map).addAnnotations(.matching { $0.count == 2 }).called(1)
    }

    @Test("The added point carries the annotation's coordinate")
    func addsPointAtCoordinate() {
        coordinator.updateAnnotations([annotation(1, latitude: 46, longitude: 7)], mapView: map)

        verify(map).addAnnotations(.matching { annotations in
            guard let point = annotations.first as? SwiftUIAnnotationPoint else { return false }
            return point.coordinate.latitude == 46 && point.coordinate.longitude == 7
        }).called(1)
    }

    // MARK: Updating

    @Test("An annotation that stays on the map is not added again")
    func keepsExistingPoint() {
        coordinator.updateAnnotations([annotation(1)], mapView: map)
        coordinator.updateAnnotations([annotation(1)], mapView: map)

        verify(map).addAnnotations(.any).called(1)
    }

    @Test("A moved annotation keeps its point and takes the new coordinate")
    func movesExistingPoint() {
        coordinator.updateAnnotations([annotation(1, latitude: 1)], mapView: map)
        coordinator.updateAnnotations([annotation(1, latitude: 2)], mapView: map)

        verify(map).addAnnotations(.matching { annotations in
            (annotations.first as? SwiftUIAnnotationPoint)?.coordinate.latitude == 2
        }).called(1)
        verify(map).removeAnnotations(.any).called(0)
    }

    @Test("A new annotation is not rendered before the map asks for its view")
    func doesNotRenderNewAnnotation() {
        coordinator.updateAnnotations([annotation(1)], mapView: map)

        verify(map).view(for: .any).called(0)
    }

    @Test("The first update after adding renders the content once")
    func rendersAfterAdding() {
        let view = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")
        given(map).view(for: .any).willReturn(view)
        coordinator.updateAnnotations([annotation(1, contentKey: "a")], mapView: map)

        coordinator.updateAnnotations([annotation(1, contentKey: "a")], mapView: map)

        verify(map).view(for: .any).called(1)
    }

    @Test("A moved annotation does not render its content again")
    func movesWithoutRendering() {
        let view = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")
        given(map).view(for: .any).willReturn(view)
        coordinator.updateAnnotations([annotation(1, contentKey: "a")], mapView: map)
        // The first update after adding has no recorded content key yet and renders once.
        coordinator.updateAnnotations([annotation(1, contentKey: "a")], mapView: map)

        coordinator.updateAnnotations([annotation(1, contentKey: "a", latitude: 2)], mapView: map)

        verify(map).view(for: .any).called(1)
    }

    @Test("A changed content key renders the attached view again")
    func rendersChangedContent() {
        let view = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")
        given(map).view(for: .any).willReturn(view)
        coordinator.updateAnnotations(
            [annotation(1, contentKey: "a", size: CGSize(width: 24, height: 24))],
            mapView: map
        )
        // The first update after adding has no recorded content key yet and renders once.
        coordinator.updateAnnotations(
            [annotation(1, contentKey: "a", size: CGSize(width: 24, height: 24))],
            mapView: map
        )

        coordinator.updateAnnotations(
            [annotation(1, contentKey: "b", size: CGSize(width: 40, height: 40))],
            mapView: map
        )

        verify(map).view(for: .any).called(2)
        #expect(abs(view.bounds.width - 40) < 0.5)
    }

    @Test("A changed stacking order restacks the attached view")
    func restacksChangedZIndex() {
        let view = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")
        given(map).view(for: .any).willReturn(view)
        coordinator.updateAnnotations([annotation(1, zIndex: 1)], mapView: map)

        coordinator.updateAnnotations([annotation(1, zIndex: 5)], mapView: map)

        #expect(view.layer.zPosition == 5)
    }

    // MARK: Removing

    @Test("An annotation missing from the list is removed")
    func removesMissingAnnotation() {
        coordinator.updateAnnotations([annotation(1), annotation(2)], mapView: map)

        coordinator.updateAnnotations([annotation(2)], mapView: map)

        verify(map).removeAnnotations(.matching { $0.count == 1 }).called(1)
    }

    @Test("An empty list removes every annotation")
    func removesEveryAnnotation() {
        coordinator.updateAnnotations([annotation(1), annotation(2)], mapView: map)

        coordinator.updateAnnotations([], mapView: map)

        verify(map).removeAnnotations(.matching { $0.count == 2 }).called(1)
    }

    @Test("After the map is removed, its annotations are added to the next map")
    func addsAnnotationsAfterMapRemoval() {
        coordinator.updateAnnotations([annotation(1)], mapView: map)

        coordinator.mapWasRemoved()
        coordinator.updateAnnotations([annotation(1)], mapView: map)

        verify(map).addAnnotations(.any).called(2)
    }

    @Test("An unchanged list leaves the map untouched")
    func skipsUnchangedList() {
        coordinator.updateAnnotations([annotation(1)], mapView: map)

        coordinator.updateAnnotations([annotation(1)], mapView: map)

        verify(map).addAnnotations(.any).called(1)
        verify(map).removeAnnotations(.any).called(0)
    }

    // MARK: Views

    @Test("A view is created for a point of this coordinator")
    func createsView() throws {
        let point = SwiftUIAnnotationPoint(annotation(1, size: CGSize(width: 30, height: 20)))

        let createdView = coordinator.mapView(map, viewFor: point)

        let view = try #require(createdView as? SwiftUIAnnotationView)
        #expect((view.annotation as AnyObject?) === point)
        #expect(abs(view.bounds.width - 30) < 0.5)
        #expect(abs(view.bounds.height - 20) < 0.5)
    }

    @Test("A dequeued view is configured for the new annotation")
    func reusesDequeuedView() {
        let reused = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")
        given(map).dequeueReusableAnnotationView(withIdentifier: .any).willReturn(reused)
        let point = SwiftUIAnnotationPoint(annotation(1, size: CGSize(width: 40, height: 12)))

        let createdView = coordinator.mapView(map, viewFor: point)

        #expect(createdView === reused)
        #expect(abs(reused.bounds.width - 40) < 0.5)
    }

    @Test("The view is requested with the coordinator's reuse identifier")
    func usesReuseIdentifier() {
        let point = SwiftUIAnnotationPoint(annotation(1))

        _ = coordinator.mapView(map, viewFor: point)

        verify(map).dequeueReusableAnnotationView(withIdentifier: .value("swiftui-annotation")).called(1)
    }

    @Test("The rendered content key is recorded when a view is provided")
    func recordsContentKey() {
        let point = SwiftUIAnnotationPoint(annotation(1, contentKey: "a"))

        _ = coordinator.mapView(map, viewFor: point)

        #expect(point.renderedContentKey == AnyHashable("a"))
    }

    @Test("A foreign annotation does not get a SwiftUI view")
    func ignoresForeignAnnotation() {
        let providedView = coordinator.mapView(map, viewFor: MLNPointAnnotation())

        #expect(providedView == nil)
        verify(map).dequeueReusableAnnotationView(withIdentifier: .any).called(0)
    }

    // MARK: Support

    private func annotation(
        _ id: Int,
        contentKey: AnyHashable = 0,
        latitude: Double = 0,
        longitude: Double = 0,
        zIndex: Double = 0,
        size: CGSize = CGSize(width: 24, height: 24)
    ) -> MapViewAnnotation {
        MapViewAnnotation(id: id,
                          coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
                          contentKey: contentKey,
                          zIndex: zIndex)
        {
            Color.red.frame(width: size.width, height: size.height)
        }
    }
}
