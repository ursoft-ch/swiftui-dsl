import CoreLocation
import SwiftUI
import Testing
@testable import MapLibreSwiftUI

@MainActor
struct MapViewAnnotationTests {
    private let coordinate = CLLocationCoordinate2D(latitude: 47.0, longitude: 8.0)

    @Test("Defaults are centered, not interactive and have a stable content key")
    func defaults() {
        let annotation = MapViewAnnotation(id: "pin", coordinate: coordinate) {
            EmptyView()
        }

        #expect(annotation.id == AnyHashable("pin"))
        #expect(annotation.coordinate.latitude == 47.0)
        #expect(annotation.coordinate.longitude == 8.0)
        #expect(annotation.anchor == .center)
        #expect(!annotation.allowsHitTesting)
        #expect(annotation.contentKey == AnyHashable(0))
        #expect(annotation.zIndex == 0)
    }

    @Test("Anchor, hit testing and content key are stored")
    func options() {
        let annotation = MapViewAnnotation(id: 1,
                                           coordinate: coordinate,
                                           anchor: .bottom,
                                           allowsHitTesting: true,
                                           contentKey: "cluster-3",
                                           zIndex: 7)
        {
            EmptyView()
        }

        #expect(annotation.anchor == .bottom)
        #expect(annotation.allowsHitTesting)
        #expect(annotation.contentKey == AnyHashable("cluster-3"))
        #expect(annotation.zIndex == 7)
    }

    @Test("The content is only rendered when it is used")
    func contentIsLazy() {
        let counter = RenderCounter()
        let annotation = MapViewAnnotation(id: 1, coordinate: coordinate) {
            countedText(counter)
        }

        #expect(counter.value == 0)
        _ = annotation.content()
        #expect(counter.value == 1)
    }

    private final class RenderCounter {
        var value = 0
    }

    private func countedText(_ counter: RenderCounter) -> some View {
        counter.value += 1
        return Text("\(counter.value)")
    }
}
