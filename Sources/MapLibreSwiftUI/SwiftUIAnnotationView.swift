import MapLibre
import SwiftUI
import UIKit

/// The annotation the map keeps for a ``MapViewAnnotation``.
///
/// Holds the current coordinate and content; the view is looked up by MapLibre through
/// the coordinator's `mapView(_:viewFor:)`.
final class SwiftUIAnnotationPoint: MLNPointAnnotation {

    /// The current annotation state.
    var annotation: MapViewAnnotation
    /// Content actually rendered in the current view, to avoid re-hosting it on every update.
    var renderedContentKey: AnyHashable?

    init(_ annotation: MapViewAnnotation) {
        self.annotation = annotation
        super.init()
        self.coordinate = annotation.coordinate
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }
}

/// A `MLNAnnotationView` that hosts SwiftUI content.
///
/// MapLibre positions the view with the camera, so the content does not lag behind the map.
@MainActor
final class SwiftUIAnnotationView: MLNAnnotationView {

    private let hosting = UIHostingController(rootView: AnyView(EmptyView()))

    override init(annotation: MLNAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        self.backgroundColor = .clear
        self.hosting.view.backgroundColor = .clear
        self.hosting.view.insetsLayoutMarginsFromSafeArea = false
        self.addSubview(self.hosting.view)
        self.isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        self.hosting.rootView = AnyView(EmptyView())
        self.bounds = .zero
    }

    /// Renders `annotation`'s content and sizes the view to it.
    func configure(with annotation: MapViewAnnotation) {
        self.hosting.rootView = annotation.content()
        let size = self.fittingContentSize()
        self.hosting.view.frame = CGRect(origin: .zero, size: size)
        self.bounds = CGRect(origin: .zero, size: size)
        self.centerOffset = annotation.anchor == .bottom
            ? CGVector(dx: 0, dy: -size.height / 2)
            : .zero
        self.isUserInteractionEnabled = annotation.allowsHitTesting
    }

    /// Ideal size of the hosted content.
    private func fittingContentSize() -> CGSize {
        if #available(iOS 16.0, *) {
            return self.hosting.sizeThatFits(in: UIView.layoutFittingCompressedSize)
        }
        return self.hosting.view.systemLayoutSizeFitting(
            UIView.layoutFittingCompressedSize,
            withHorizontalFittingPriority: .fittingSizeLevel,
            verticalFittingPriority: .fittingSizeLevel
        )
    }
}
