import MapLibre
import SwiftUI
import UIKit

/// The annotation the map keeps for a ``MapViewAnnotation``.
///
/// Holds the current coordinate and content; MapLibre asks the delegate for a view
/// (`mapView(_:viewFor:)`), which forwards to ``AnnotationCoordinator``.
final class SwiftUIAnnotationPoint: MLNPointAnnotation {
    /// The current annotation state.
    var annotation: MapViewAnnotation
    /// Content actually rendered in the current view, to avoid re-hosting it on every update.
    var renderedContentKey: AnyHashable?

    init(_ annotation: MapViewAnnotation) {
        self.annotation = annotation
        super.init()
        coordinate = annotation.coordinate
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("SwiftUIAnnotationPoint is created by the coordinator, never from a nib or a storyboard.")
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
        backgroundColor = .clear
        hosting.view.backgroundColor = .clear
        hosting.view.insetsLayoutMarginsFromSafeArea = false
        // Annotations sit anywhere on the map, so the hosted content must not apply the device
        // safe area. Otherwise UIKit pushes it down by the top inset and the content draws
        // below its anchor.
        if #available(iOS 16.4, *) {
            hosting.safeAreaRegions = []
        }
        addSubview(hosting.view)
        isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("SwiftUIAnnotationView is created by the map, never from a nib or a storyboard.")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        hosting.rootView = AnyView(EmptyView())
        bounds = .zero
    }

    /// Safe area regions the hosted content follows; empty keeps it at its anchor.
    @available(iOS 16.4, *)
    var hostingSafeAreaRegions: SafeAreaRegions {
        hosting.safeAreaRegions
    }

    /// Renders `annotation`'s content and sizes the view to it.
    func configure(with annotation: MapViewAnnotation) {
        hosting.rootView = annotation.content()
        let size = fittingContentSize()
        hosting.view.frame = CGRect(origin: .zero, size: size)
        bounds = CGRect(origin: .zero, size: size)
        centerOffset = annotation.anchor == .bottom
            ? CGVector(dx: 0, dy: -size.height / 2)
            : .zero
        isUserInteractionEnabled = annotation.allowsHitTesting
        layer.zPosition = CGFloat(annotation.zIndex)
    }

    /// Ideal size of the hosted content.
    private func fittingContentSize() -> CGSize {
        // Propose an unbounded size: an annotation is as large as its content wants to be.
        // Asking for the compressed size squeezes text to zero width, which leaves the view
        // at its padding only.
        if #available(iOS 16.0, *) {
            return hosting.sizeThatFits(in: UIView.layoutFittingExpandedSize)
        }
        return hosting.view.systemLayoutSizeFitting(
            UIView.layoutFittingExpandedSize,
            withHorizontalFittingPriority: .fittingSizeLevel,
            verticalFittingPriority: .fittingSizeLevel
        )
    }
}
