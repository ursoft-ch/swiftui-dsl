import CoreLocation
import SwiftUI

#Preview("SwiftUI Annotations") {
    let center = CLLocationCoordinate2D(latitude: 47.3769, longitude: 8.5417)

    MapView(styleURL: demoTilesURL, camera: .constant(.center(center, zoom: 12))) {
        // Intentionally empty: the annotations carry the content.
    }
    .mapAnnotations([
        MapViewAnnotation(id: "badge", coordinate: center) {
            Text("42")
                .font(.headline)
                .foregroundStyle(.white)
                .padding(10)
                .background(Circle().fill(.blue))
        },
        MapViewAnnotation(id: "pin",
                          coordinate: CLLocationCoordinate2D(latitude: center.latitude - 0.01,
                                                             longitude: center.longitude),
                          anchor: .bottom)
        {
            Image(systemName: "mappin.circle.fill")
                .font(.largeTitle)
                .foregroundStyle(.white, .red)
        },
    ])
    .ignoresSafeArea(.all)
}
