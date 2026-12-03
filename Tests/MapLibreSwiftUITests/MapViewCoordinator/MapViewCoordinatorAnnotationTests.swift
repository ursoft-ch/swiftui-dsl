import CoreLocation
import MapLibre
import Mockable
import SwiftUI
import Testing
@testable import MapLibreSwiftUI

@MainActor
struct MapViewCoordinatorAnnotationTests {
    let annotationCoordinator = MockAnnotationCoordinating(policy: .relaxedVoid)
    let map = MockMLNMapViewRepresentable(policy: .relaxedVoid)
    let coordinator: MapViewCoordinator<MLNMapViewController>

    init() {
        coordinator = .arrange(annotationCoordinator: annotationCoordinator)
    }

    @Test("Annotation updates are forwarded to the annotation coordinator")
    func forwardsUpdate() {
        coordinator.updateAnnotations([annotation(1)], mapView: map)

        verify(annotationCoordinator)
            .updateAnnotations(.matching { $0.count == 1 }, mapView: .any)
            .called(1)
    }

    @Test("View requests are forwarded to the annotation coordinator")
    func forwardsViewRequest() {
        let view = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")
        given(annotationCoordinator).mapView(.any, viewFor: .any).willReturn(view)
        let point = SwiftUIAnnotationPoint(annotation(1))

        let providedView = coordinator.view(for: point, mapView: map)

        #expect(providedView === view)
        verify(annotationCoordinator).mapView(.any, viewFor: .any).called(1)
    }

    private func annotation(_ id: Int) -> MapViewAnnotation {
        MapViewAnnotation(id: id, coordinate: CLLocationCoordinate2D(latitude: 0, longitude: 0)) {
            Color.red.frame(width: 24, height: 24)
        }
    }
}
