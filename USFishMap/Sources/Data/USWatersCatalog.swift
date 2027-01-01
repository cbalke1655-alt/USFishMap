import CoreLocation
import Foundation

/// Built-in reference catalog covering US Ocean Coasts, Bays, all 5 Great Lakes,
/// and major US inland fishing lakes across the country — paired with live MapKit search
/// so anglers can also search EVERY lake, pond, river, bay, or ocean spot in all 50 states.
enum USWatersCatalog {
    static let featured: [USWaterBody] = [
        // MARK: - US Ocean Coasts & Bays
        USWaterBody(
            id: "ocean-atlantic-ne",
            name: "Atlantic Ocean — Northeast Coast",
            stateOrRegion: "ME / MA / RI / NY / NJ",
            category: .ocean,
            latitude: 41.3500, longitude: -70.6500,
            maxDepthFeet: 600, avgDepthFeet: 120,
            areaLabel: "US East Coast",
            targetSpecies: ["Striped Bass", "Bluefish", "Fluke", "Black Sea Bass", "Bluefin Tuna", "Cod"],
            topTechniques: ["Trolling tube-and-worm", "Bucktail jigs", "Live bunker", "Bottom rigs on wrecks"],
            notes: "Watch NOAA tide rips around shoals and inlets; NOAA ENC depth soundings active."
        ),
        USWaterBody(
            id: "ocean-atlantic-se",
            name: "Atlantic Ocean — Southeast & Outer Banks",
            stateOrRegion: "NC / SC / GA / FL",
            category: .ocean,
            latitude: 35.2200, longitude: -75.5200,
            maxDepthFeet: 1200, avgDepthFeet: 95,
            areaLabel: "Gulf Stream Corridor",
            targetSpecies: ["Mahi-Mahi", "Wahoo", "King Mackerel", "Red Drum", "Sailfish", "Snapper"],
            topTechniques: ["Trolling ballyhoo", "Live bait slow-troll", "Vertical jigging ledges"],
            notes: "Gulf Stream temperature breaks hold pelagic species; monitor wave height & small craft advisories."
        ),
        USWaterBody(
            id: "ocean-florida-keys",
            name: "Florida Keys & Reef Tract",
            stateOrRegion: "FL",
            category: .ocean,
            latitude: 24.7100, longitude: -81.0900,
            maxDepthFeet: 450, avgDepthFeet: 35,
            areaLabel: "Atlantic / Florida Bay",
            targetSpecies: ["Tarpon", "Snook", "Mutton Snapper", "Yellowtail Snapper", "Mahi-Mahi", "Bonefish"],
            topTechniques: ["Chumming reef edges", "Live pilchards", "Flats sight-casting"],
            notes: "Watch shallow coral patches on NOAA ENC depth charts."
        ),
        USWaterBody(
            id: "ocean-gulf-east",
            name: "Gulf of Mexico — Florida & Alabama",
            stateOrRegion: "FL / AL / MS",
            category: .bayAndEstuary,
            latitude: 30.2200, longitude: -86.5200,
            maxDepthFeet: 600, avgDepthFeet: 70,
            areaLabel: "Northern Gulf",
            targetSpecies: ["Red Snapper", "Grouper", "Redfish", "Speckled Trout", "Cobia", "Kingfish"],
            topTechniques: ["Bottom fishing artificial reefs", "Popping corks inshore", "Sight casting"],
            notes: "Check federal & state Red Snapper season dates; strong afternoon summer storms possible."
        ),
        USWaterBody(
            id: "ocean-gulf-west",
            name: "Gulf of Mexico — Texas & Louisiana",
            stateOrRegion: "LA / TX",
            category: .bayAndEstuary,
            latitude: 29.1500, longitude: -94.7500,
            maxDepthFeet: 500, avgDepthFeet: 60,
            areaLabel: "Western Gulf",
            targetSpecies: ["Redfish", "Speckled Trout", "Flounder", "Red Snapper", "Yellowfin Tuna"],
            topTechniques: ["Live shrimp under cork", "Soft plastics on shell reefs", "Offshore rig fishing"],
            notes: "Oil rigs and jetties hold structure-oriented game fish; monitor NOAA Galveston/Venice tides."
        ),
        USWaterBody(
            id: "ocean-pacific-ca",
            name: "Pacific Ocean — California Coast",
            stateOrRegion: "CA",
            category: .ocean,
            latitude: 33.4800, longitude: -117.7500,
            maxDepthFeet: 1500, avgDepthFeet: 180,
            areaLabel: "US West Coast",
            targetSpecies: ["Yellowtail", "Bluefin Tuna", "Calico Bass", "Halibut", "Rockfish", "Lingcod"],
            topTechniques: ["Fly-lined sardines", "Kelp paddy jigging", "Dropper loops"],
            notes: "Long-period Pacific swells build quickly; check swell period and marine fog forecasts."
        ),
        USWaterBody(
            id: "ocean-pacific-nw",
            name: "Pacific Ocean & Puget Sound — PNW",
            stateOrRegion: "OR / WA",
            category: .ocean,
            latitude: 47.6200, longitude: -122.4500,
            maxDepthFeet: 930, avgDepthFeet: 205,
            areaLabel: "Pacific Northwest",
            targetSpecies: ["Chinook Salmon", "Coho Salmon", "Pacific Halibut", "Lingcod", "Dungeness Crab"],
            topTechniques: ["Downrigger flasher + hoochie", "Mooching herring", "Heavy jigs"],
            notes: "Strong tidal currents in Puget Sound & Columbia Bar — check NOAA tides before launching."
        ),
        USWaterBody(
            id: "bay-chesapeake",
            name: "Chesapeake Bay",
            stateOrRegion: "MD / VA",
            category: .bayAndEstuary,
            latitude: 38.6500, longitude: -76.4000,
            maxDepthFeet: 174, avgDepthFeet: 21,
            areaLabel: "2.87M acres",
            targetSpecies: ["Striped Bass (Rockfish)", "Blue Catfish", "White Perch", "Cobia", "Red Drum"],
            topTechniques: ["Trolling umbrella rigs", "Jigging channel edges", "Live-lining spot"],
            notes: "Largest US estuary; NOAA ENC charts detail shipping channels & shoals."
        ),
        USWaterBody(
            id: "ocean-alaska",
            name: "Cook Inlet & Gulf of Alaska",
            stateOrRegion: "AK",
            category: .ocean,
            latitude: 59.6200, longitude: -151.6000,
            maxDepthFeet: 700, avgDepthFeet: 160,
            areaLabel: "Southcentral AK",
            targetSpecies: ["Pacific Halibut", "King Salmon", "Silver Salmon", "Rockfish", "Lingcod"],
            topTechniques: ["Heavy circle-hook bait rigs", "Trolling herring"],
            notes: "Extreme 20+ ft tide swings — always check NOAA tide predictions & VHF Channel 16."
        ),
        USWaterBody(
            id: "ocean-hawaii",
            name: "Kona Coast — Pacific Ocean",
            stateOrRegion: "HI",
            category: .ocean,
            latitude: 19.6400, longitude: -156.0500,
            maxDepthFeet: 3000, avgDepthFeet: 600,
            areaLabel: "Hawaiian Islands",
            targetSpecies: ["Blue Marlin", "Yellowfin Tuna (Ahi)", "Mahi-Mahi", "Ono (Wahoo)"],
            topTechniques: ["High-speed skirted trolling lures", "Live aku bait"],
            notes: "Deep water drops to 1,000+ ft just miles offshore."
        ),

        // MARK: - The 5 Great Lakes (NOAA ENC Depth Charts Supported!)
        USWaterBody(
            id: "gl-superior",
            name: "Lake Superior",
            stateOrRegion: "MI / MN / WI",
            category: .greatLake,
            latitude: 47.4500, longitude: -87.8000,
            maxDepthFeet: 1332, avgDepthFeet: 483,
            areaLabel: "20.3M acres",
            targetSpecies: ["Lake Trout", "Coho Salmon", "Chinook Salmon", "Steelhead", "Walleye"],
            topTechniques: ["Downrigger spoons", "Dipsy divers", "Jigging deep reefs"],
            notes: "Cold water & rapid wave buildup; NOAA ENC depth charts cover entire US shoreline."
        ),
        USWaterBody(
            id: "gl-michigan",
            name: "Lake Michigan",
            stateOrRegion: "MI / WI / IL / IN",
            category: .greatLake,
            latitude: 43.9500, longitude: -87.0500,
            maxDepthFeet: 923, avgDepthFeet: 279,
            areaLabel: "14.3M acres",
            targetSpecies: ["Chinook Salmon", "Lake Trout", "Smallmouth Bass", "Yellow Perch", "Walleye"],
            topTechniques: ["Trolling flasher/flies", "Ned rigs on rocky flats (Door County)", "Pier casting"],
            notes: "Watch offshore wind shifts; NOAA ENC soundings & nearshore wave buoys available."
        ),
        USWaterBody(
            id: "gl-huron",
            name: "Lake Huron & Saginaw Bay",
            stateOrRegion: "MI",
            category: .greatLake,
            latitude: 44.3000, longitude: -83.4000,
            maxDepthFeet: 750, avgDepthFeet: 195,
            areaLabel: "14.7M acres",
            targetSpecies: ["Walleye", "Smallmouth Bass", "Lake Trout", "Atlantic Salmon", "Pike"],
            topTechniques: ["Crawler harnesses", "Crankbaits over reefs", "Trolling spoons"],
            notes: "Saginaw Bay is one of America's premier walleye fisheries."
        ),
        USWaterBody(
            id: "gl-erie",
            name: "Lake Erie",
            stateOrRegion: "OH / MI / PA / NY",
            category: .greatLake,
            latitude: 41.7800, longitude: -82.6800,
            maxDepthFeet: 210, avgDepthFeet: 62,
            areaLabel: "6.35M acres",
            targetSpecies: ["Walleye", "Yellow Perch", "Smallmouth Bass", "Steelhead"],
            topTechniques: ["Trolling Bandit/Reef Runner crankbaits", "Perch spreaders", "Drop-shotting humps"],
            notes: "Shallow basin builds steep waves fast in NE/SW winds — check wind gusts closely!"
        ),
        USWaterBody(
            id: "gl-ontario",
            name: "Lake Ontario",
            stateOrRegion: "NY",
            category: .greatLake,
            latitude: 43.5500, longitude: -76.9000,
            maxDepthFeet: 802, avgDepthFeet: 283,
            areaLabel: "4.7M acres",
            targetSpecies: ["Chinook Salmon", "Brown Trout", "Lake Trout", "Smallmouth Bass", "Walleye"],
            topTechniques: ["Downrigger spoons & meat rigs", "Spring shoreline stickbaits"],
            notes: "World-class king salmon fishery along NY's south shore."
        ),

        // MARK: - Iconic US Inland Lakes & Reservoirs
        USWaterBody(
            id: "lake-okeechobee",
            name: "Lake Okeechobee",
            stateOrRegion: "FL",
            category: .inlandLake,
            latitude: 26.9400, longitude: -80.8200,
            maxDepthFeet: 12, avgDepthFeet: 9,
            areaLabel: "467,000 acres",
            targetSpecies: ["Largemouth Bass", "Black Crappie (Specks)", "Bluegill", "Catfish"],
            topTechniques: ["Flipping mats", "Swim jigs", "Live wild shiners", "Topwater frogs"],
            notes: "Shallow, grassy basin; wind can muddy open water quickly."
        ),
        USWaterBody(
            id: "lake-fork",
            name: "Lake Fork",
            stateOrRegion: "TX",
            category: .inlandLake,
            latitude: 32.8480, longitude: -95.5900,
            maxDepthFeet: 70, avgDepthFeet: 24,
            areaLabel: "27,690 acres",
            targetSpecies: ["Trophy Largemouth Bass", "Crappie", "Channel Catfish", "Sunfish"],
            topTechniques: ["Texas-rigged plastics in standing timber", "Deep crankbaits", "Jigs"],
            notes: "Stay in marked boat lanes due to abundant standing timber."
        ),
        USWaterBody(
            id: "lake-texoma",
            name: "Lake Texoma",
            stateOrRegion: "TX / OK",
            category: .inlandLake,
            latitude: 33.8600, longitude: -96.6500,
            maxDepthFeet: 100, avgDepthFeet: 30,
            areaLabel: "89,000 acres",
            targetSpecies: ["Striped Bass", "Smallmouth Bass", "Blue Catfish", "Crappie"],
            topTechniques: ["Live shad", "Topwater pencils", "Slab spoons on ledges"],
            notes: "Famous self-sustaining striper fishery; requires TX/OK Lake Texoma license."
        ),
        USWaterBody(
            id: "lake-sam-rayburn",
            name: "Sam Rayburn Reservoir",
            stateOrRegion: "TX",
            category: .inlandLake,
            latitude: 31.1800, longitude: -94.2500,
            maxDepthFeet: 80, avgDepthFeet: 25,
            areaLabel: "114,500 acres",
            targetSpecies: ["Largemouth Bass", "Crappie", "Catfish", "White Bass"],
            topTechniques: ["Lipless crankbaits over hydrilla", "Carolina rigs on drains"],
            notes: "Largest lake wholly within Texas."
        ),
        USWaterBody(
            id: "lake-toledo-bend",
            name: "Toledo Bend Reservoir",
            stateOrRegion: "TX / LA",
            category: .inlandLake,
            latitude: 31.4200, longitude: -93.6500,
            maxDepthFeet: 110, avgDepthFeet: 24,
            areaLabel: "185,000 acres",
            targetSpecies: ["Largemouth Bass", "Crappie", "Striped Bass", "Bream"],
            topTechniques: ["Deep diving crankbaits", "Flipping grass", "Brushpile crappie jigs"],
            notes: "Follow marked navigation channels around submerged timber."
        ),
        USWaterBody(
            id: "lake-ozarks",
            name: "Lake of the Ozarks",
            stateOrRegion: "MO",
            category: .inlandLake,
            latitude: 38.1400, longitude: -92.7500,
            maxDepthFeet: 130, avgDepthFeet: 35,
            areaLabel: "54,000 acres",
            targetSpecies: ["Largemouth Bass", "Crappie", "Blue Catfish", "White Bass"],
            topTechniques: ["Skipping jigs under boat docks", "Brush piles", "Shaky heads"],
            notes: "Heavy summer weekend boat traffic on the main channel — fish coves early."
        ),
        USWaterBody(
            id: "lake-table-rock",
            name: "Table Rock Lake",
            stateOrRegion: "MO / AR",
            category: .inlandLake,
            latitude: 36.5900, longitude: -93.4500,
            maxDepthFeet: 220, avgDepthFeet: 63,
            areaLabel: "43,100 acres",
            targetSpecies: ["Spotted Bass", "Smallmouth Bass", "Largemouth Bass", "Crappie"],
            topTechniques: ["Drop shots", "Ned rigs on gravel points", "Jerkbaits in winter"],
            notes: "Ultra-clear Ozark highland reservoir; finesse lines shine."
        ),
        USWaterBody(
            id: "lake-guntersville",
            name: "Lake Guntersville",
            stateOrRegion: "AL",
            category: .inlandLake,
            latitude: 34.4300, longitude: -86.2500,
            maxDepthFeet: 60, avgDepthFeet: 15,
            areaLabel: "69,100 acres",
            targetSpecies: ["Largemouth Bass", "Crappie", "Sauger", "Catfish"],
            topTechniques: ["Hollow-body frogs over milfoil", "Chatterbaits", "Ledge cranking"],
            notes: "Premier Tennessee River grass & ledge bass fishery."
        ),
        USWaterBody(
            id: "lake-kentucky",
            name: "Kentucky Lake & Lake Barkley",
            stateOrRegion: "KY / TN",
            category: .inlandLake,
            latitude: 36.6800, longitude: -88.0600,
            maxDepthFeet: 75, avgDepthFeet: 20,
            areaLabel: "160,300 acres",
            targetSpecies: ["Crappie", "Largemouth Bass", "Smallmouth Bass", "Blue Catfish", "Redear"],
            topTechniques: ["Spider-rigging crappie", "Main-river ledge swimbaits", "Drift fishing catfish"],
            notes: "Watch TVA generation current schedules for ledge bites."
        ),
        USWaterBody(
            id: "lake-lanier",
            name: "Lake Lanier",
            stateOrRegion: "GA",
            category: .inlandLake,
            latitude: 34.2300, longitude: -83.9700,
            maxDepthFeet: 160, avgDepthFeet: 60,
            areaLabel: "38,000 acres",
            targetSpecies: ["Spotted Bass", "Striped Bass", "Crappie", "Catfish"],
            topTechniques: ["Topwater walking baits over brush", "Live blueback herring", "Drop shot"],
            notes: "Clear water with submerged timber & brush piles in 20–35 ft."
        ),
        USWaterBody(
            id: "lake-chickamauga",
            name: "Lake Chickamauga",
            stateOrRegion: "TN",
            category: .inlandLake,
            latitude: 35.2500, longitude: -85.1000,
            maxDepthFeet: 75, avgDepthFeet: 18,
            areaLabel: "36,240 acres",
            targetSpecies: ["Trophy Largemouth Bass", "Crappie", "Catfish", "Striped Bass"],
            topTechniques: ["Alabama rigs", "Deep ledge plastics", "Punching grass mats"],
            notes: "Florida-strain genetics produce regular 10+ lb bass."
        ),
        USWaterBody(
            id: "lake-mille-lacs",
            name: "Mille Lacs Lake",
            stateOrRegion: "MN",
            category: .inlandLake,
            latitude: 46.2300, longitude: -93.6400,
            maxDepthFeet: 42, avgDepthFeet: 22,
            areaLabel: "132,516 acres",
            targetSpecies: ["Smallmouth Bass", "Walleye", "Muskellunge", "Northern Pike", "Perch"],
            topTechniques: ["Tube jigs on rock reefs", "Live leech rigs", "Big bucktails for muskie"],
            notes: "Big open water — monitor wind gusts closely before crossing mud flats."
        ),
        USWaterBody(
            id: "lake-woods",
            name: "Lake of the Woods",
            stateOrRegion: "MN",
            category: .inlandLake,
            latitude: 49.0200, longitude: -94.9500,
            maxDepthFeet: 210, avgDepthFeet: 26,
            areaLabel: "950,000 acres",
            targetSpecies: ["Walleye", "Sauger", "Northern Pike", "Muskie", "Lake Sturgeon"],
            topTechniques: ["Jig & minnow", "Downrigger crankbaits on Big Traverse", "Spinner rigs"],
            notes: "Watch the US/Canada maritime border line if fishing north of the Angle."
        ),
        USWaterBody(
            id: "lake-champlain",
            name: "Lake Champlain",
            stateOrRegion: "VT / NY",
            category: .inlandLake,
            latitude: 44.5200, longitude: -73.3200,
            maxDepthFeet: 400, avgDepthFeet: 64,
            areaLabel: "314,000 acres",
            targetSpecies: ["Smallmouth Bass", "Largemouth Bass", "Lake Trout", "Landlocked Salmon", "Pike"],
            topTechniques: ["Jerkbaits & drop shots", "Trolling spoons", "Grass flipping"],
            notes: "NOAA ENC depth charts also cover Lake Champlain!"
        ),
        USWaterBody(
            id: "lake-mead",
            name: "Lake Mead",
            stateOrRegion: "NV / AZ",
            category: .inlandLake,
            latitude: 36.1400, longitude: -114.4500,
            maxDepthFeet: 532, avgDepthFeet: 170,
            areaLabel: "157,900 acres",
            targetSpecies: ["Striped Bass", "Largemouth Bass", "Smallmouth Bass", "Channel Catfish"],
            topTechniques: ["Topwater boils", "Anchored anchovies", "Deep vertical spoons"],
            notes: "Check current lake elevation & active launch ramp status before trailering."
        ),
        USWaterBody(
            id: "lake-powell",
            name: "Lake Powell",
            stateOrRegion: "UT / AZ",
            category: .inlandLake,
            latitude: 37.0600, longitude: -111.2400,
            maxDepthFeet: 560, avgDepthFeet: 132,
            areaLabel: "161,000 acres",
            targetSpecies: ["Striped Bass", "Smallmouth Bass", "Walleye", "Largemouth Bass", "Crappie"],
            topTechniques: ["Spoons & anchovies on canyon walls", "Tube jigs", "Trolling crankbaits"],
            notes: "Remote canyon waters with limited cell service — note closest city distance on SOS."
        ),
        USWaterBody(
            id: "lake-tahoe",
            name: "Lake Tahoe",
            stateOrRegion: "CA / NV",
            category: .inlandLake,
            latitude: 39.0968, longitude: -120.0324,
            maxDepthFeet: 1645, avgDepthFeet: 989,
            areaLabel: "122,200 acres",
            targetSpecies: ["Mackinaw (Lake Trout)", "Kokanee Salmon", "Rainbow Trout", "Brown Trout"],
            topTechniques: ["Deep downrigger trolling", "Dodger + hoochie for kokanee", "Jigging 150–300 ft"],
            notes: "Second deepest lake in the US; cold water year-round."
        ),
        USWaterBody(
            id: "lake-clear-ca",
            name: "Clear Lake",
            stateOrRegion: "CA",
            category: .inlandLake,
            latitude: 39.0400, longitude: -122.7600,
            maxDepthFeet: 59, avgDepthFeet: 27,
            areaLabel: "43,785 acres",
            targetSpecies: ["Trophy Largemouth Bass", "Crappie", "Channel Catfish", "Hitch"],
            topTechniques: ["Big swimbaits", "Flipping tules", "Deep rock cranking"],
            notes: "Consistently ranked among the best trophy bass lakes in the western US."
        ),
        USWaterBody(
            id: "lake-flathead",
            name: "Flathead Lake",
            stateOrRegion: "MT",
            category: .inlandLake,
            latitude: 47.8800, longitude: -114.1200,
            maxDepthFeet: 370, avgDepthFeet: 164,
            areaLabel: "126,000 acres",
            targetSpecies: ["Lake Trout", "Lake Whitefish", "Yellow Perch", "Smallmouth Bass"],
            topTechniques: ["Deep vertical jigging", "Trolling flashers & plugs"],
            notes: "Largest natural freshwater lake west of the Mississippi."
        ),
        USWaterBody(
            id: "lake-oahe",
            name: "Lake Oahe",
            stateOrRegion: "SD / ND",
            category: .inlandLake,
            latitude: 45.1000, longitude: -100.2800,
            maxDepthFeet: 205, avgDepthFeet: 63,
            areaLabel: "370,000 acres",
            targetSpecies: ["Walleye", "Chinook Salmon", "Northern Pike", "Smallmouth Bass", "Catfish"],
            topTechniques: ["Bottom bouncers & spinners", "Leadcore crankbaits", "Downriggers near dam"],
            notes: "Massive Missouri River reservoir spanning 231 miles."
        ),
        USWaterBody(
            id: "lake-winnebago",
            name: "Lake Winnebago",
            stateOrRegion: "WI",
            category: .inlandLake,
            latitude: 44.0200, longitude: -88.4200,
            maxDepthFeet: 21, avgDepthFeet: 15,
            areaLabel: "137,700 acres",
            targetSpecies: ["Walleye", "White Bass", "Yellow Perch", "Muskie", "Lake Sturgeon"],
            topTechniques: ["Trolling flicker shads", "Reef jigging", "Ice fishing"],
            notes: "Shallow basin with quick wind chop; stay alert for summer squalls."
        ),
        USWaterBody(
            id: "lake-norman",
            name: "Lake Norman",
            stateOrRegion: "NC",
            category: .inlandLake,
            latitude: 35.5100, longitude: -80.9300,
            maxDepthFeet: 110, avgDepthFeet: 33,
            areaLabel: "32,475 acres",
            targetSpecies: ["Spotted Bass", "Striped Bass", "Largemouth Bass", "Blue Catfish", "Crappie"],
            topTechniques: ["Dock skipping", "Shaky heads", "Live shad near warm water discharges"],
            notes: "Largest man-made lake in North Carolina."
        ),
        USWaterBody(
            id: "lake-santee",
            name: "Santee Cooper (Marion & Moultrie)",
            stateOrRegion: "SC",
            category: .inlandLake,
            latitude: 33.4200, longitude: -80.1800,
            maxDepthFeet: 75, avgDepthFeet: 16,
            areaLabel: "170,000 acres",
            targetSpecies: ["Giant Blue Catfish", "Largemouth Bass", "Shellcracker", "Crappie", "Striper"],
            topTechniques: ["Drift-fishing cut shad", "Pitching cypress knees"],
            notes: "Watch submerged cypress stumps in Lake Marion."
        )
    ]

    static func nearestFeaturedWater(to location: CLLocation, maxMiles: Double = 45) -> USWaterBody? {
        featured
            .map { (body: $0, miles: $0.distanceMiles(from: location)) }
            .filter { $0.miles <= maxMiles }
            .min(by: { $0.miles < $1.miles })?
            .body
    }
}
