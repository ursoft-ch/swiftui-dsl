import CoreLocation
import SwiftUI
import Testing
@testable import MapLibreSwiftUI

@MainActor
struct AnnotationsTests {
    private static let zurich = CLLocationCoordinate2D(latitude: 47.3769, longitude: 8.5417)
    private static let pinCoordinate = CLLocationCoordinate2D(latitude: 47.3669, longitude: 8.5417)

    @Test
    func centerAndBottomAnchors() async throws {
        try await assertView {
            MapView(styleURL: demoTilesURL, camera: .constant(.center(Self.zurich, zoom: 12))) {
                // The style stays empty on purpose: the annotations carry the content.
            }
            .mapAnnotations([
                MapViewAnnotation(id: "badge", coordinate: Self.zurich) {
                    Text("42")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(Circle().fill(.blue))
                },
                MapViewAnnotation(id: "pin", coordinate: Self.pinCoordinate, anchor: .bottom) {
                    Image(systemName: "mappin.circle.fill")
                        .font(.largeTitle)
                        .foregroundStyle(.white, .red)
                },
            ])
            .ignoresSafeArea(.all)
        }
    }
}
