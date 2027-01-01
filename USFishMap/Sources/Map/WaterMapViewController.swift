import Combine
import CoreLocation
import MapKit
import UIKit

final class SpotPinAnnotation: NSObject, MKAnnotation {
    let pin: FishingSpotPin
    var coordinate: CLLocationCoordinate2D { pin.coordinate }
    var title: String? { pin.title }
    var subtitle: String? {
        var parts: [String] = []
        if !pin.species.isEmpty { parts.append(pin.species) }
        if let ft = pin.depthFeet { parts.append(String(format: "%.1f ft", ft)) }
        if !pin.notes.isEmpty { parts.append(pin.notes) }
        return parts.isEmpty ? pin.kind.rawValue : parts.joined(separator: " • ")
    }

    init(pin: FishingSpotPin) {
        self.pin = pin
    }
}

final class DepthSoundingAnnotation: NSObject, MKAnnotation {
    let reading: WaterDepthReading
    let useMetric: Bool
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: reading.latitude, longitude: reading.longitude)
    }
    var title: String? {
        useMetric ? "Depth: \(reading.formattedMeters)" : "Depth: \(reading.formattedFeet)"
    }
    var subtitle: String? {
        if let name = reading.waterName, !name.isEmpty {
            return "\(name) • \(reading.sourceLabel)"
        }
        return reading.sourceLabel
    }

    init(reading: WaterDepthReading, useMetric: Bool) {
        self.reading = reading
        self.useMetric = useMetric
    }
}

final class MarineEmergencyAnnotation: NSObject, MKAnnotation {
    let place: MarineEmergencyPlace
    var coordinate: CLLocationCoordinate2D { place.mapItem.placemark.coordinate }
    var title: String? { place.name }
    var subtitle: String? { "\(String(format: "%.1f", place.distanceMiles)) mi \(place.bearingCardinal)" }

    init(place: MarineEmergencyPlace) {
        self.place = place
    }
}

@MainActor
final class WaterMapViewController: UIViewController {
    private let state: FishingAppState
    private let mapView = MKMapView()

    private var noaaOverlay: NOAADepthChartOverlay?
    private var seaMapOverlay: OpenSeaMapOverlay?
    private var radarOverlay: StormRadarOverlay?
    private var cancellables: Set<AnyCancellable> = []

    private var lastCameraTrigger: Int = -1
    private var lastSyncedPins: [FishingSpotPin] = []
    private var lastSyncedTappedDepth: WaterDepthReading?
    private var lastSyncedUseMetric: Bool = false
    private var lastSyncedEmergencyIDs: [UUID] = []

    init(state: FishingAppState) {
        self.state = state
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupMap()
        bindState()
        syncAll()
    }

    private func setupMap() {
        mapView.translatesAutoresizingMaskIntoConstraints = false
        mapView.delegate = self
        mapView.showsUserLocation = true
        mapView.showsCompass = true
        mapView.showsScale = true

        view.addSubview(mapView)
        NSLayoutConstraint.activate([
            mapView.topAnchor.constraint(equalTo: view.topAnchor),
            mapView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mapView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            mapView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // Tap anywhere on the water to get instant depth sounding
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleMapTap(_:)))
        tap.cancelsTouchesInView = false
        mapView.addGestureRecognizer(tap)

        let initial = MKMapCamera(
            lookingAtCenter: state.activeCoordinate,
            fromDistance: 20_000,
            pitch: 0,
            heading: 0
        )
        mapView.setCamera(initial, animated: false)
    }

    @objc private func handleMapTap(_ gesture: UITapGestureRecognizer) {
        let point = gesture.location(in: mapView)
        // Ignore taps directly on an existing annotation pin so callouts open normally
        if let hit = mapView.hitTest(point, with: nil),
           hit is MKAnnotationView || hit.superview is MKAnnotationView {
            return
        }
        let coord = mapView.convert(point, toCoordinateFrom: mapView)
        state.inspectDepthAtTappedCoordinate(coord)
    }

    private func bindState() {
        state.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.syncAll()
            }
            .store(in: &cancellables)
    }

    private func syncAll() {
        syncBaseMapType()
        syncOverlays()
        syncCamera()
        syncSpotAnnotations()
        syncTappedDepthAnnotation()
        syncEmergencyAnnotations()
    }

    private func syncBaseMapType() {
        let desired: MKMapType = state.showSatelliteHybrid ? .hybrid : .standard
        if mapView.mapType != desired {
            mapView.mapType = desired
        }
    }

    private func syncOverlays() {
        if state.showNOAADepthCharts {
            if noaaOverlay == nil {
                let overlay = NOAADepthChartOverlay()
                noaaOverlay = overlay
                mapView.addOverlay(overlay, level: .aboveLabels)
            }
        } else if let existing = noaaOverlay {
            mapView.removeOverlay(existing)
            noaaOverlay = nil
        }

        if state.showOpenSeaMap {
            if seaMapOverlay == nil {
                let overlay = OpenSeaMapOverlay()
                seaMapOverlay = overlay
                mapView.addOverlay(overlay, level: .aboveLabels)
            }
        } else if let existing = seaMapOverlay {
            mapView.removeOverlay(existing)
            seaMapOverlay = nil
        }

        if state.showStormRadar {
            if radarOverlay == nil {
                let overlay = StormRadarOverlay()
                radarOverlay = overlay
                mapView.addOverlay(overlay, level: .aboveLabels)
            }
        } else if let existing = radarOverlay {
            mapView.removeOverlay(existing)
            radarOverlay = nil
        }
    }

    private func syncCamera() {
        guard state.cameraMoveTrigger != lastCameraTrigger,
              let target = state.cameraTargetCoordinate else { return }
        lastCameraTrigger = state.cameraMoveTrigger
        let cam = MKMapCamera(
            lookingAtCenter: target,
            fromDistance: state.cameraTargetDistanceMeters,
            pitch: 0,
            heading: 0
        )
        mapView.setCamera(cam, animated: true)
    }

    private func syncSpotAnnotations() {
        guard state.spotPins != lastSyncedPins else { return }
        lastSyncedPins = state.spotPins
        let existing = mapView.annotations.compactMap { $0 as? SpotPinAnnotation }
        if !existing.isEmpty { mapView.removeAnnotations(existing) }
        let fresh = state.spotPins.map { SpotPinAnnotation(pin: $0) }
        if !fresh.isEmpty { mapView.addAnnotations(fresh) }
    }

    private func syncTappedDepthAnnotation() {
        guard state.tappedDepth != lastSyncedTappedDepth || state.useMetricDepth != lastSyncedUseMetric else { return }
        lastSyncedTappedDepth = state.tappedDepth
        lastSyncedUseMetric = state.useMetricDepth

        let existing = mapView.annotations.compactMap { $0 as? DepthSoundingAnnotation }
        if !existing.isEmpty { mapView.removeAnnotations(existing) }

        if let reading = state.tappedDepth {
            let ann = DepthSoundingAnnotation(reading: reading, useMetric: state.useMetricDepth)
            mapView.addAnnotation(ann)
            mapView.selectAnnotation(ann, animated: true)
        }
    }

    private func syncEmergencyAnnotations() {
        let ids = state.emergencyPlaces.map(\.id)
        guard ids != lastSyncedEmergencyIDs else { return }
        lastSyncedEmergencyIDs = ids

        let existing = mapView.annotations.compactMap { $0 as? MarineEmergencyAnnotation }
        if !existing.isEmpty { mapView.removeAnnotations(existing) }
        let fresh = state.emergencyPlaces.map { MarineEmergencyAnnotation(place: $0) }
        if !fresh.isEmpty { mapView.addAnnotations(fresh) }
    }
}

extension WaterMapViewController: MKMapViewDelegate {
    func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
        if let noaa = overlay as? NOAADepthChartOverlay {
            let r = MKTileOverlayRenderer(tileOverlay: noaa)
            r.alpha = 0.85
            return r
        }
        if let sea = overlay as? OpenSeaMapOverlay {
            let r = MKTileOverlayRenderer(tileOverlay: sea)
            r.alpha = 0.92
            return r
        }
        if let radar = overlay as? StormRadarOverlay {
            let r = MKTileOverlayRenderer(tileOverlay: radar)
            r.alpha = 0.58
            return r
        }
        return MKOverlayRenderer(overlay: overlay)
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        if let depthAnn = annotation as? DepthSoundingAnnotation {
            let id = "DepthSounding"
            let view = (mapView.dequeueReusableAnnotationView(withIdentifier: id) as? MKMarkerAnnotationView)
                ?? MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: id)
            view.annotation = annotation
            view.markerTintColor = .systemTeal
            view.glyphImage = UIImage(systemName: "arrow.down.to.line")
            view.displayPriority = .required
            view.canShowCallout = true
            let clearBtn = UIButton(type: .system)
            clearBtn.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
            clearBtn.tintColor = .secondaryLabel
            clearBtn.frame = CGRect(x: 0, y: 0, width: 28, height: 28)
            view.rightCalloutAccessoryView = clearBtn
            return view
        }

        if let emAnn = annotation as? MarineEmergencyAnnotation {
            let id = "MarineEmergency"
            let view = (mapView.dequeueReusableAnnotationView(withIdentifier: id) as? MKMarkerAnnotationView)
                ?? MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: id)
            view.annotation = annotation
            view.markerTintColor = emAnn.place.category.uiColor
            view.glyphImage = UIImage(systemName: emAnn.place.category.symbolName)
            view.glyphTintColor = .white
            view.displayPriority = .required
            view.canShowCallout = true
            view.rightCalloutAccessoryView = nil
            return view
        }

        if let spotAnn = annotation as? SpotPinAnnotation {
            let id = "SpotPin"
            let view = (mapView.dequeueReusableAnnotationView(withIdentifier: id) as? MKMarkerAnnotationView)
                ?? MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: id)
            view.annotation = annotation
            view.markerTintColor = spotAnn.pin.kind.uiColor
            view.glyphImage = UIImage(systemName: spotAnn.pin.kind.symbolName)
            view.glyphTintColor = .white
            view.displayPriority = .required
            view.canShowCallout = true
            let deleteBtn = UIButton(type: .system)
            deleteBtn.setImage(UIImage(systemName: "trash.circle.fill"), for: .normal)
            deleteBtn.tintColor = .systemRed
            deleteBtn.frame = CGRect(x: 0, y: 0, width: 30, height: 30)
            view.rightCalloutAccessoryView = deleteBtn
            return view
        }

        return nil
    }

    func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, calloutAccessoryControlTapped control: UIControl) {
        if let spotAnn = view.annotation as? SpotPinAnnotation {
            state.removeSpotPin(spotAnn.pin)
        } else if view.annotation is DepthSoundingAnnotation {
            state.clearTappedDepth()
        }
    }
}
