import AppKit
import MapKit
import SwiftUI

enum MapOverlayLayer: String, CaseIterable, Identifiable {
    case aqi = "usepa-aqi"
    case pm25 = "usepa-pm25"
    case none = "none"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .aqi: return "空气站点"
        case .pm25: return "PM2.5"
        case .none: return "纯净地图"
        }
    }
}

/// Manages an independent floating native macOS window for the interactive MapKit + AQICN tile climate map.
/// Created lazily only when the user clicks the Map button, keeping menu-bar memory minimal.
@MainActor
public final class ClimateMapWindowController {
    private var window: NSWindow?
    private let store: AirQualityStore

    public init(store: AirQualityStore) {
        self.store = store
    }

    public func toggleWindow() {
        if let window, window.isVisible {
            window.close()
            return
        }
        showWindow()
    }

    public func showWindow() {
        if let existing = window {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let contentView = ClimateMapRootView(store: store)
        let hosting = NSHostingController(rootView: contentView)

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 790, height: 560),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        win.title = "森息 · 全国实时空气与多城气候地图"
        win.contentViewController = hosting
        win.isReleasedWhenClosed = false
        win.minSize = NSSize(width: 640, height: 460)
        win.center()
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.window = win
    }
}

private struct ClimateMapRootView: View {
    @ObservedObject var store: AirQualityStore
    @State private var overlayLayer: MapOverlayLayer = .aqi

    private var palette: ThemePalette {
        ThemePalette.resolve(mode: store.settings.themeMode)
    }

    var body: some View {
        HStack(spacing: 0) {
            // Left cross-city temperature & AQI comparison sidebar
            VStack(alignment: .leading, spacing: 8) {
                Text("关注城市温差与空气对比")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(palette.accentDeep)
                    .padding(.horizontal, 4)

                let snaps = store.cities.compactMap { store.cityStates[$0.id]?.snapshot }
                let globalMin = snaps.compactMap(\.minTempC).min() ?? 0
                let globalMax = snaps.compactMap(\.maxTempC).max() ?? 25
                let span = max(1, globalMax - globalMin)

                ScrollView {
                    VStack(spacing: 7) {
                        ForEach(store.cities) { city in
                            let snap = store.cityStates[city.id]?.snapshot
                            let isSelected = (city.id == store.selectedCity.id)

                            Button {
                                store.selectCity(city)
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(city.name)
                                            .font(.system(size: 12.5, weight: .bold))
                                            .foregroundColor(palette.inkPrimary)
                                        Spacer()
                                        if let snap {
                                            Image(systemName: snap.weatherSymbol)
                                                .font(.system(size: 12))
                                                .foregroundColor(palette.accentMid)
                                            Text(snap.roundedTempText)
                                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                                .monospacedDigit()
                                                .foregroundColor(palette.inkPrimary)
                                        }
                                    }

                                    if let snap, let lo = snap.minTempC, let hi = snap.maxTempC {
                                        let leftFrac = Double(lo - globalMin) / Double(span)
                                        let widthFrac = max(0.14, Double(hi - lo) / Double(span))
                                        HStack(spacing: 5) {
                                            Text("\(lo)°")
                                                .font(.system(size: 9.5))
                                                .monospacedDigit()
                                                .foregroundColor(palette.inkTertiary)
                                            GeometryReader { geo in
                                                ZStack(alignment: .leading) {
                                                    Capsule().fill(palette.border).frame(height: 4.5)
                                                    Capsule()
                                                        .fill(
                                                            LinearGradient(
                                                                colors: [Color(hex: 0x4A90A4), Color(hex: 0x3D9970), Color(hex: 0xD49B35)],
                                                                startPoint: .leading,
                                                                endPoint: .trailing
                                                            )
                                                        )
                                                        .frame(width: max(8, geo.size.width * widthFrac), height: 4.5)
                                                        .offset(x: geo.size.width * leftFrac)
                                                }
                                                .frame(height: 5)
                                            }
                                            .frame(height: 5)
                                            Text("\(hi)°")
                                                .font(.system(size: 9.5))
                                                .monospacedDigit()
                                                .foregroundColor(palette.inkTertiary)
                                        }
                                    }

                                    if let snap {
                                        HStack {
                                            Text("\(snap.level.shortLabel) \(snap.aqi)")
                                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                                .monospacedDigit()
                                                .foregroundColor(SenXiTheme.color(for: snap.level))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 1.5)
                                                .background(Capsule().fill(SenXiTheme.softBackground(for: snap.level)))

                                            Spacer()

                                            if let h = snap.humidityPercent {
                                                Text("湿度 \(h)%")
                                                    .font(.system(size: 9.5))
                                                    .monospacedDigit()
                                                    .foregroundColor(palette.inkTertiary)
                                            }
                                        }
                                    }
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(palette.card))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .strokeBorder(isSelected ? palette.accentDeep : palette.border, lineWidth: isSelected ? 1.5 : 0.75)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
            .padding(11)
            .frame(width: 215)
            .background(palette.canvas)

            Divider().overlay(palette.border)

            // Right native MapKit + AQICN live tile overlay
            ZStack(alignment: .topTrailing) {
                NativeClimateMapView(
                    cities: store.cities,
                    selectedCity: store.selectedCity,
                    cityStates: store.cityStates,
                    overlayLayer: overlayLayer,
                    onSelectCity: { store.selectCity($0) }
                )

                // Layer selector pill
                HStack(spacing: 3) {
                    ForEach(MapOverlayLayer.allCases) { layer in
                        let isAct = (overlayLayer == layer)
                        Button {
                            overlayLayer = layer
                        } label: {
                            Text(layer.title)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundColor(isAct ? palette.accentDeep : palette.inkSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(isAct ? palette.card : Color.clear)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .padding(12)
            }
        }
        .preferredColorScheme(palette.isDark ? .dark : .light)
    }
}

private final class CityMapAnnotation: NSObject, MKAnnotation {
    let city: City
    let snapshot: CityAirSnapshot?
    let isSelected: Bool
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: city.latitude, longitude: city.longitude)
    }
    var title: String? {
        if let snapshot {
            return "\(city.name) \(snapshot.roundedTempText) · AQI \(snapshot.aqi)"
        }
        return city.name
    }

    init(city: City, snapshot: CityAirSnapshot?, isSelected: Bool) {
        self.city = city
        self.snapshot = snapshot
        self.isSelected = isSelected
    }
}

private struct NativeClimateMapView: NSViewRepresentable {
    let cities: [City]
    let selectedCity: City
    let cityStates: [String: CityRuntimeState]
    let overlayLayer: MapOverlayLayer
    let onSelectCity: (City) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelectCity: onSelectCity)
    }

    func makeNSView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.mapType = .mutedStandard
        mapView.showsCompass = true
        mapView.showsZoomControls = true

        let initialCenter = CLLocationCoordinate2D(latitude: 31.2, longitude: 108.5)
        let initialSpan = MKCoordinateSpan(latitudeDelta: 24.0, longitudeDelta: 30.0)
        mapView.setRegion(MKCoordinateRegion(center: initialCenter, span: initialSpan), animated: false)
        return mapView
    }

    func updateNSView(_ mapView: MKMapView, context: Context) {
        context.coordinator.onSelectCity = onSelectCity

        // Update AQICN transparent tile overlay only when layer changes
        if context.coordinator.currentLayer != overlayLayer {
            mapView.removeOverlays(mapView.overlays)
            if overlayLayer != .none {
                let template = "https://tiles.aqicn.org/tiles/\(overlayLayer.rawValue)/{z}/{x}/{y}.png"
                let tileOverlay = MKTileOverlay(urlTemplate: template)
                tileOverlay.canReplaceMapContent = false
                tileOverlay.maximumZ = 16
                mapView.addOverlay(tileOverlay, level: .aboveLabels)
            }
            context.coordinator.currentLayer = overlayLayer
        }

        // Refresh city annotations
        mapView.removeAnnotations(mapView.annotations)
        let annotations = cities.map { city in
            CityMapAnnotation(
                city: city,
                snapshot: cityStates[city.id]?.snapshot,
                isSelected: city.id == selectedCity.id
            )
        }
        mapView.addAnnotations(annotations)

        // Smoothly fly to newly selected city
        if context.coordinator.lastFocusedCityID != selectedCity.id {
            context.coordinator.lastFocusedCityID = selectedCity.id
            let target = CLLocationCoordinate2D(latitude: selectedCity.latitude, longitude: selectedCity.longitude)
            let region = MKCoordinateRegion(center: target, span: MKCoordinateSpan(latitudeDelta: 8.5, longitudeDelta: 10.5))
            mapView.setRegion(region, animated: true)
        }
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var onSelectCity: (City) -> Void
        var currentLayer: MapOverlayLayer? = nil
        var lastFocusedCityID: String? = nil

        init(onSelectCity: @escaping (City) -> Void) {
            self.onSelectCity = onSelectCity
        }

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let tileOverlay = overlay as? MKTileOverlay {
                let renderer = MKTileOverlayRenderer(tileOverlay: tileOverlay)
                renderer.alpha = 0.85
                return renderer
            }
            return MKOverlayRenderer(overlay: overlay)
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            guard let cityAnn = annotation as? CityMapAnnotation else { return nil }
            let identifier = "SenXiCityMarker"
            let marker = (mapView.dequeueReusableAnnotationView(withIdentifier: identifier) as? MKMarkerAnnotationView)
                ?? MKMarkerAnnotationView(annotation: cityAnn, reuseIdentifier: identifier)

            marker.annotation = cityAnn
            marker.canShowCallout = true
            marker.titleVisibility = .visible
            marker.subtitleVisibility = .hidden

            if let snap = cityAnn.snapshot {
                marker.markerTintColor = cityAnn.isSelected ? NSColor(hex: 0x1B4332) : SenXiTheme.nsColor(for: snap.level)
                marker.glyphText = "\(snap.aqi)"
            } else {
                marker.markerTintColor = NSColor(hex: 0x2D6A4F)
                marker.glyphText = "•"
            }
            return marker
        }

        func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
            if let cityAnn = view.annotation as? CityMapAnnotation {
                onSelectCity(cityAnn.city)
            }
        }
    }
}
