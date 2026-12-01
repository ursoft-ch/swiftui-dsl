import CoreLocation
import MapLibre
import SwiftUI
import Testing
@testable import MapLibreSwiftUI

@MainActor
struct SwiftUIAnnotationViewTests {
    private let coordinate = CLLocationCoordinate2D(latitude: 0, longitude: 0)

    @Test("The view takes the size of the hosted content")
    func sizesToContent() {
        let view = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")

        view.configure(with: annotation(size: CGSize(width: 30, height: 20)))

        #expect(abs(view.bounds.width - 30) < 0.5)
        #expect(abs(view.bounds.height - 20) < 0.5)
        #expect(view.centerOffset == .zero)
        #expect(!view.isUserInteractionEnabled)
    }

    @Test("A bottom anchored annotation offsets the view by half its height")
    func bottomAnchor() {
        let view = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")

        view.configure(with: annotation(anchor: .bottom, size: CGSize(width: 30, height: 20)))

        #expect(view.centerOffset.dx == 0)
        #expect(abs(view.centerOffset.dy + view.bounds.height / 2) < 0.5)
    }

    @Test("Hit testing follows the annotation")
    func hitTesting() {
        let view = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")

        view.configure(with: annotation(allowsHitTesting: true))
        #expect(view.isUserInteractionEnabled)

        view.configure(with: annotation(allowsHitTesting: false))
        #expect(!view.isUserInteractionEnabled)
    }

    @Test("Reuse clears content and size")
    func reuse() {
        let view = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")
        view.configure(with: annotation(size: CGSize(width: 30, height: 20)))

        view.prepareForReuse()

        #expect(view.bounds == .zero)
    }

    @Test("The hosted content ignores the device safe area")
    func ignoresSafeArea() {
        guard #available(iOS 16.4, *) else { return }
        let view = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")

        #expect(view.hostingSafeAreaRegions.isEmpty)
    }

    @Test("Configuring again replaces the content and the anchor")
    func reconfigures() {
        let view = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")
        view.configure(with: annotation(size: CGSize(width: 24, height: 24)))

        view.configure(with: annotation(anchor: .bottom, size: CGSize(width: 40, height: 12)))

        #expect(abs(view.bounds.width - 40) < 0.5)
        #expect(abs(view.bounds.height - 12) < 0.5)
        #expect(abs(view.centerOffset.dy + 6) < 0.5)
    }

    @Test("A reused view renders its content again once it is configured")
    func reuseThenConfigure() {
        let view = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")
        view.configure(with: annotation())
        view.prepareForReuse()

        view.configure(with: annotation(size: CGSize(width: 24, height: 24)))

        #expect(abs(view.bounds.width - 24) < 0.5)
        #expect(abs(view.bounds.height - 24) < 0.5)
    }

    @Test("Content with text sizes to the text and its padding")
    func sizesTextContent() {
        let view = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")

        view.configure(with: MapViewAnnotation(id: 1, coordinate: coordinate) {
            Text("42")
                .font(.headline)
                .padding(10)
                .background(Circle().fill(.blue))
        })

        // 17 pt text plus 10 pt padding on each side is about 44 pt.
        #expect(view.bounds.width > 40, "width is \(view.bounds.width)")
        #expect(view.bounds.height > 40, "height is \(view.bounds.height)")
    }

    @Test("The stacking order follows the annotation")
    func stackingOrder() {
        let view = SwiftUIAnnotationView(annotation: nil, reuseIdentifier: "test")

        view.configure(with: annotation(zIndex: 7))

        #expect(view.layer.zPosition == 7)
    }

    private func annotation(anchor: MapViewAnnotation.Anchor = .center,
                            allowsHitTesting: Bool = false,
                            size: CGSize = CGSize(width: 24, height: 24),
                            zIndex: Double = 0) -> MapViewAnnotation
    {
        MapViewAnnotation(id: 1,
                          coordinate: coordinate,
                          anchor: anchor,
                          allowsHitTesting: allowsHitTesting,
                          zIndex: zIndex)
        {
            Color.red.frame(width: size.width, height: size.height)
        }
    }
}
