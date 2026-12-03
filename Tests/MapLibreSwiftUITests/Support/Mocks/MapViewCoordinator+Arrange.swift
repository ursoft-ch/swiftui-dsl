import MapLibre
import SwiftUI
@testable import MapLibreSwiftUI

@MainActor
extension MapViewCoordinator where T == MLNMapViewController {
    static func arrange(
        cameraCoordinator: any CameraCoordinating = CameraCoordinator(),
        annotationCoordinator: any AnnotationCoordinating = AnnotationCoordinator(),
        camera: Binding<MapViewCamera> = .constant(.default())
    ) -> MapViewCoordinator<MLNMapViewController> {
        MapViewCoordinator(
            parent: .arrange(camera: camera),
            onGesture: { _, _ in },
            onViewProxyChanged: { _ in },
            proxyUpdateMode: .onFinish,
            cameraCoordinator: cameraCoordinator,
            annotationCoordinator: annotationCoordinator
        )
    }
}
