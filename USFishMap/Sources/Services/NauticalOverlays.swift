import Foundation
import MapKit

/// Official NOAA Electronic Navigational Chart (ENC) live tile overlay.
/// Renders US depth soundings, depth contours, shoals, buoys, wrecks, and navigation channels
/// across all US oceans, bays, Intracoastal Waterway, and Great Lakes (100% free, no API key).
final class NOAADepthChartOverlay: MKTileOverlay {
    init() {
        super.init(urlTemplate: nil)
        self.canReplaceMapContent = false
        self.minimumZ = 4
        self.maximumZ = 16
    }

    override func url(forTilePath path: MKTileOverlayPath) -> URL {
        let bbox = Self.webMercatorBBox(z: path.z, x: path.x, y: path.y)
        let urlString = "https://gis.charttools.noaa.gov/arcgis/rest/services/MCS/ENCOnline/MapServer/exts/MaritimeChartService/MapServer/export?bbox=\(bbox.minX),\(bbox.minY),\(bbox.maxX),\(bbox.maxY)&bboxSR=3857&imageSR=3857&size=256,256&format=png32&transparent=true&f=image"
        return URL(string: urlString)!
    }

    private static func webMercatorBBox(z: Int, x: Int, y: Int) -> (minX: Double, minY: Double, maxX: Double, maxY: Double) {
        let originShift = 20037508.342789244
        let tilesPerSide = pow(2.0, Double(z))
        let tileSizeMeters = (2.0 * originShift) / tilesPerSide

        let minX = -originShift + Double(x) * tileSizeMeters
        let maxX = minX + tileSizeMeters
        let maxY = originShift - Double(y) * tileSizeMeters
        let minY = maxY - tileSizeMeters
        return (minX, minY, maxX, maxY)
    }
}

/// Free OpenSeaMap seamark overlay (buoys, marinas, lighthouses, anchorages).
final class OpenSeaMapOverlay: MKTileOverlay {
    init() {
        super.init(urlTemplate: "https://tiles.openseamap.org/seamark/{z}/{x}/{y}.png")
        self.canReplaceMapContent = false
        self.minimumZ = 6
        self.maximumZ = 17
    }
}

/// Live US NEXRAD storm radar overlay so anglers see lightning & squalls approaching on open water.
final class StormRadarOverlay: MKTileOverlay {
    private let bucket: Int

    init() {
        let b = Int(Date().timeIntervalSince1970 / 180)
        self.bucket = b
        super.init(
            urlTemplate: "https://mesonet.agron.iastate.edu/cache/tile.py/1.0.0/nexrad-n0q-900913/{z}/{x}/{y}.png?t=\(b)"
        )
        self.canReplaceMapContent = false
        self.minimumZ = 3
        self.maximumZ = 12
    }

    override func url(forTilePath path: MKTileOverlayPath) -> URL {
        let s = "https://mesonet.agron.iastate.edu/cache/tile.py/1.0.0/nexrad-n0q-900913/\(path.z)/\(path.x)/\(path.y).png?t=\(bucket)"
        return URL(string: s)!
    }
}
