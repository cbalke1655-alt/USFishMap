import Foundation

enum FishHabitat: String, Codable {
    case freshwater = "Freshwater"
    case saltwater = "Saltwater"
    case both = "Fresh & Saltwater"
}

struct FishSpeciesInfo: Identifiable, Equatable {
    let id: String
    let commonName: String
    let scientificName: String
    let habitat: FishHabitat
    let keyMarkings: String
    let typicalLengthInches: String
    let safetyTip: String?
    /// Standard fisheries shape factor: Weight (lbs) ≈ (Length_in ^ 3) / shapeFactor
    let weightShapeFactor: Double
    /// Keywords matched against Apple Vision labels or color/habitat heuristics
    let matchKeywords: [String]

    func estimateWeightLbs(forLengthInches length: Double) -> Double {
        guard length > 1 else { return 0 }
        return pow(length, 3.0) / weightShapeFactor
    }
}

struct FishIDCandidate: Identifiable, Equatable {
    let id = UUID()
    let species: FishSpeciesInfo
    let confidencePercent: Int
    let reason: String
}

struct FishIDResult: Equatable {
    let candidates: [FishIDCandidate]
    let aiSummary: String?
    let safetyNote: String?
    let methodLabel: String
}

/// Comprehensive reference of 28 major US freshwater & saltwater game fish with
/// identification traits, safety handling notes, and fisheries length-to-weight formulas.
enum USFishSpeciesGuide {
    static let all: [FishSpeciesInfo] = [
        // Freshwater
        FishSpeciesInfo(
            id: "largemouth-bass",
            commonName: "Largemouth Bass",
            scientificName: "Micropterus salmoides",
            habitat: .freshwater,
            keyMarkings: "Olive-green back, dark horizontal lateral stripe, upper jaw extends PAST the back of the eye.",
            typicalLengthInches: "12–22 in",
            safetyTip: "Safe to lip-grip by lower jaw; support belly on heavy fish.",
            weightShapeFactor: 1600,
            matchKeywords: ["bass", "largemouth", "perch", "freshwater", "green"]
        ),
        FishSpeciesInfo(
            id: "smallmouth-bass",
            commonName: "Smallmouth Bass",
            scientificName: "Micropterus dolomieu",
            habitat: .freshwater,
            keyMarkings: "Bronze-brown sides with dark vertical bars, red-orange eye, upper jaw ends BEFORE back of eye.",
            typicalLengthInches: "12–20 in",
            safetyTip: "Safe to lip-grip; strong fighter — wet hands before release.",
            weightShapeFactor: 1750,
            matchKeywords: ["bass", "smallmouth", "bronze", "brown"]
        ),
        FishSpeciesInfo(
            id: "spotted-bass",
            commonName: "Spotted Bass",
            scientificName: "Micropterus punctulatus",
            habitat: .freshwater,
            keyMarkings: "Dark broken diamond blotches along side, rough tooth patch on tongue, jaw does not extend past eye.",
            typicalLengthInches: "11–18 in",
            safetyTip: "Safe to lip-grip by lower jaw.",
            weightShapeFactor: 1700,
            matchKeywords: ["bass", "spotted", "green"]
        ),
        FishSpeciesInfo(
            id: "striped-bass",
            commonName: "Striped Bass",
            scientificName: "Morone saxatilis",
            habitat: .both,
            keyMarkings: "Bright silver flanks with 7–8 unbroken dark horizontal stripes running from gill to tail.",
            typicalLengthInches: "18–38 in",
            safetyTip: "Sharp gill plates (operculum) — hold by lip or cradle belly.",
            weightShapeFactor: 2100,
            matchKeywords: ["striped", "bass", "silver", "stripe", "rockfish"]
        ),
        FishSpeciesInfo(
            id: "black-crappie",
            commonName: "Black Crappie",
            scientificName: "Pomoxis nigromaculatus",
            habitat: .freshwater,
            keyMarkings: "Deep flat silver-green body covered in irregular black speckles; 7–8 dorsal spines.",
            typicalLengthInches: "8–15 in",
            safetyTip: "Paper-thin mouth; handle gently.",
            weightShapeFactor: 1650,
            matchKeywords: ["crappie", "panfish", "speckled", "silver", "perch"]
        ),
        FishSpeciesInfo(
            id: "bluegill",
            commonName: "Bluegill / Sunfish",
            scientificName: "Lepomis macrochirus",
            habitat: .freshwater,
            keyMarkings: "Round flat body, dark blue/black ear flap on gill cover, faint vertical bars, orange/yellow breast.",
            typicalLengthInches: "6–11 in",
            safetyTip: "Spiny dorsal fin — slide hand front-to-back to flatten spines.",
            weightShapeFactor: 1300,
            matchKeywords: ["bluegill", "sunfish", "bream", "panfish", "perch"]
        ),
        FishSpeciesInfo(
            id: "walleye",
            commonName: "Walleye",
            scientificName: "Sander vitreus",
            habitat: .freshwater,
            keyMarkings: "Golden-olive body, glassy milky-white reflective eyes, white tip on lower tail lobe, sharp teeth.",
            typicalLengthInches: "15–28 in",
            safetyTip: "Sharp teeth AND razor-sharp gill plates — do NOT lip-grip!",
            weightShapeFactor: 2700,
            matchKeywords: ["walleye", "perch", "gold", "pike", "sauger"]
        ),
        FishSpeciesInfo(
            id: "yellow-perch",
            commonName: "Yellow Perch",
            scientificName: "Perca flavescens",
            habitat: .freshwater,
            keyMarkings: "Golden-yellow flanks with 6–8 dark vertical saddle bars, bright orange lower fins.",
            typicalLengthInches: "7–13 in",
            safetyTip: "Sharp gill covers & dorsal spines.",
            weightShapeFactor: 2100,
            matchKeywords: ["perch", "yellow", "stripe"]
        ),
        FishSpeciesInfo(
            id: "northern-pike",
            commonName: "Northern Pike",
            scientificName: "Esox lucius",
            habitat: .freshwater,
            keyMarkings: "Long torpedo green body covered in light bean-shaped horizontal spots, duckbill snout full of sharp teeth.",
            typicalLengthInches: "22–40 in",
            safetyTip: "Extremely sharp teeth & gill rakers — always use jaw spreaders & pliers!",
            weightShapeFactor: 3500,
            matchKeywords: ["pike", "pickerel", "muskie", "gar", "barracuda", "long"]
        ),
        FishSpeciesInfo(
            id: "muskellunge",
            commonName: "Muskellunge (Muskie)",
            scientificName: "Esox masquinongy",
            habitat: .freshwater,
            keyMarkings: "Light bronze/silver body with dark vertical bars or spots, pointed tail tips, massive duckbill jaw.",
            typicalLengthInches: "30–50 in",
            safetyTip: "Razor teeth — use heavy net & long-nose pliers; keep fish wet.",
            weightShapeFactor: 3400,
            matchKeywords: ["muskie", "pike", "long"]
        ),
        FishSpeciesInfo(
            id: "channel-catfish",
            commonName: "Channel Catfish",
            scientificName: "Ictalurus punctatus",
            habitat: .freshwater,
            keyMarkings: "Smooth scaleless blue-gray/olive skin with scattered black spots, deeply forked tail, 8 whisker barbels.",
            typicalLengthInches: "14–30 in",
            safetyTip: "Watch sharp pectoral & dorsal fin spines (can inflict painful punctures)!",
            weightShapeFactor: 2800,
            matchKeywords: ["catfish", "whisker", "barbel", "bullhead"]
        ),
        FishSpeciesInfo(
            id: "blue-catfish",
            commonName: "Blue Catfish",
            scientificName: "Ictalurus furcatus",
            habitat: .freshwater,
            keyMarkings: "Slate-blue to silver body with NO spots, deeply forked tail, straight-edged long anal fin (30+ rays).",
            typicalLengthInches: "18–44 in",
            safetyTip: "Strong crushing bite & sharp pectoral spines on smaller fish.",
            weightShapeFactor: 2600,
            matchKeywords: ["catfish", "blue", "silver"]
        ),
        FishSpeciesInfo(
            id: "flathead-catfish",
            commonName: "Flathead Catfish",
            scientificName: "Pylodictis olivaris",
            habitat: .freshwater,
            keyMarkings: "Mottled yellow-brown camo skin, wide flattened head, protruding lower jaw, square/rounded tail (not forked).",
            typicalLengthInches: "18–45 in",
            safetyTip: "Watch spines on smaller fish; lip-grip large fish with gloves.",
            weightShapeFactor: 2500,
            matchKeywords: ["catfish", "flathead", "brown", "mud"]
        ),
        FishSpeciesInfo(
            id: "rainbow-trout",
            commonName: "Rainbow Trout",
            scientificName: "Oncorhynchus mykiss",
            habitat: .freshwater,
            keyMarkings: "Silver body with bright pink/red horizontal band down the side, small black spots covering back and square tail.",
            typicalLengthInches: "10–24 in",
            safetyTip: "Delicate protective slime coat — wet hands before handling for catch & release.",
            weightShapeFactor: 2400,
            matchKeywords: ["trout", "rainbow", "salmon", "steelhead", "pink"]
        ),
        FishSpeciesInfo(
            id: "brown-trout",
            commonName: "Brown Trout",
            scientificName: "Salmo trutta",
            habitat: .freshwater,
            keyMarkings: "Golden-brown flanks with dark spots AND red/orange haloed spots; very few spots on tail.",
            typicalLengthInches: "12–26 in",
            safetyTip: "Wet hands before release; sharp small teeth on big browns.",
            weightShapeFactor: 2450,
            matchKeywords: ["trout", "brown", "gold"]
        ),
        FishSpeciesInfo(
            id: "lake-trout",
            commonName: "Lake Trout",
            scientificName: "Salvelinus namaycush",
            habitat: .freshwater,
            keyMarkings: "Dark gray-green body covered in pale cream spots, deeply forked tail, white leading edges on lower fins.",
            typicalLengthInches: "18–36 in",
            safetyTip: "Deep-water fish — avoid keeping out of water long.",
            weightShapeFactor: 2600,
            matchKeywords: ["trout", "lake", "char", "salmon"]
        ),
        FishSpeciesInfo(
            id: "chinook-salmon",
            commonName: "Chinook (King) Salmon",
            scientificName: "Oncorhynchus tshawytscha",
            habitat: .both,
            keyMarkings: "Blue-green back, silver flanks, black gums inside mouth, spots on BOTH upper and lower tail lobes.",
            typicalLengthInches: "24–42 in",
            safetyTip: "Check state/federal salmon harvest rules & fin-clip markings.",
            weightShapeFactor: 2150,
            matchKeywords: ["salmon", "chinook", "king", "coho", "trout", "silver"]
        ),

        // Saltwater / Ocean
        FishSpeciesInfo(
            id: "red-drum",
            commonName: "Red Drum (Redfish)",
            scientificName: "Sciaenops ocellatus",
            habitat: .saltwater,
            keyMarkings: "Copper-bronze to silver body with one or more distinct black spots near the base of the tail.",
            typicalLengthInches: "18–36 in",
            safetyTip: "Safe to handle; check state slot limits (commonly 18–27 in).",
            weightShapeFactor: 2250,
            matchKeywords: ["redfish", "drum", "copper", "bronze", "saltwater"]
        ),
        FishSpeciesInfo(
            id: "speckled-trout",
            commonName: "Spotted Seatrout (Speckled Trout)",
            scientificName: "Cynoscion nebulosus",
            habitat: .saltwater,
            keyMarkings: "Silvery-iridescent body with distinct round black spots on upper back, dorsal fin, and tail; 2 prominent front fangs.",
            typicalLengthInches: "14–25 in",
            safetyTip: "Fragile slime coat & two sharp canine teeth — handle with wet hands.",
            weightShapeFactor: 2600,
            matchKeywords: ["trout", "seatrout", "speckled", "silver", "saltwater"]
        ),
        FishSpeciesInfo(
            id: "snook",
            commonName: "Common Snook",
            scientificName: "Centropomus undecimalis",
            habitat: .saltwater,
            keyMarkings: "Silver-gold body with a bold black lateral line running straight from gill to tail; sloped forehead & protruding lower jaw.",
            typicalLengthInches: "20–38 in",
            safetyTip: "Razor-sharp gill plates! Support belly horizontally; strict Florida slot & season rules.",
            weightShapeFactor: 2300,
            matchKeywords: ["snook", "silver", "stripe", "saltwater"]
        ),
        FishSpeciesInfo(
            id: "red-snapper",
            commonName: "Red Snapper",
            scientificName: "Lutjanus campechanus",
            habitat: .saltwater,
            keyMarkings: "Bright pinkish-red body, red iris eye, triangular pointed anal fin, prominent canine teeth.",
            typicalLengthInches: "16–30 in",
            safetyTip: "Sharp teeth & dorsal spines; check federal/state open season and descending-device rules.",
            weightShapeFactor: 1850,
            matchKeywords: ["snapper", "red", "pink", "reef", "saltwater"]
        ),
        FishSpeciesInfo(
            id: "mahi-mahi",
            commonName: "Mahi-Mahi (Dolphinfish)",
            scientificName: "Coryphaena hippurus",
            habitat: .saltwater,
            keyMarkings: "Electric neon green, gold, and bright blue body, long continuous dorsal fin, blunt forehead on bulls.",
            typicalLengthInches: "24–52 in",
            safetyTip: "Extremely energetic on deck — secure quickly and watch hooks.",
            weightShapeFactor: 2800,
            matchKeywords: ["mahi", "dorado", "dolphin", "gold", "green", "blue", "tuna"]
        ),
        FishSpeciesInfo(
            id: "yellowfin-tuna",
            commonName: "Yellowfin Tuna",
            scientificName: "Thunnus albacares",
            habitat: .saltwater,
            keyMarkings: "Metallic dark-blue back, silver belly, long sickle-shaped bright yellow dorsal & anal fins, yellow finlets.",
            typicalLengthInches: "28–60 in",
            safetyTip: "Powerful offshore pelagic; check HMS federal permit requirements.",
            weightShapeFactor: 1950,
            matchKeywords: ["tuna", "mackerel", "pelagic", "blue", "yellow", "silver"]
        ),
        FishSpeciesInfo(
            id: "king-mackerel",
            commonName: "King Mackerel (Kingfish)",
            scientificName: "Scomberomorus cavalla",
            habitat: .saltwater,
            keyMarkings: "Sleek silver-blue torpedo body, sharply dipping lateral line, triangular razor teeth.",
            typicalLengthInches: "26–50 in",
            safetyTip: "Razor-sharp teeth — ALWAYS use pliers & steel leader!",
            weightShapeFactor: 3400,
            matchKeywords: ["mackerel", "kingfish", "wahoo", "barracuda", "silver"]
        ),
        FishSpeciesInfo(
            id: "flounder",
            commonName: "Flounder / Halibut (Flatfish)",
            scientificName: "Paralichthys spp.",
            habitat: .saltwater,
            keyMarkings: "Flat camouflaged brown/olive top side with BOTH eyes on one side of the head, bright white belly.",
            typicalLengthInches: "14–28 in",
            safetyTip: "Sharp needle teeth — use lip grippers or pliers.",
            weightShapeFactor: 2200,
            matchKeywords: ["flounder", "halibut", "flatfish", "sole", "fluke", "ray"]
        ),
        FishSpeciesInfo(
            id: "sheepshead",
            commonName: "Sheepshead",
            scientificName: "Archosargus probatocephalus",
            habitat: .saltwater,
            keyMarkings: "Deep silver body with 5–6 bold black vertical convict bars and human-like molar teeth for crushing barnacles.",
            typicalLengthInches: "12–22 in",
            safetyTip: "Very sharp dorsal & anal spines + strong crushing teeth.",
            weightShapeFactor: 1350,
            matchKeywords: ["sheepshead", "stripe", "porgy", "snapper", "silver"]
        ),
        FishSpeciesInfo(
            id: "tarpon",
            commonName: "Atlantic Tarpon",
            scientificName: "Megalops atlanticus",
            habitat: .saltwater,
            keyMarkings: "Mirror-like giant silver scales, upturned bony mouth, long trailing filament on dorsal fin.",
            typicalLengthInches: "36–80 in",
            safetyTip: "Keep large tarpon (40+ in) in the water when unhooking — required in FL!",
            weightShapeFactor: 2350,
            matchKeywords: ["tarpon", "silver", "bonefish", "saltwater"]
        ),
        FishSpeciesInfo(
            id: "rockfish-lingcod",
            commonName: "Pacific Rockfish / Lingcod",
            scientificName: "Sebastes / Ophiodon elongatus",
            habitat: .saltwater,
            keyMarkings: "Stout mottled red, orange, or olive-brown reef fish with spiny dorsal fins and large mouth.",
            typicalLengthInches: "14–36 in",
            safetyTip: "Mildly venomous dorsal/anal spines on rockfish & sharp teeth on lingcod — use care!",
            weightShapeFactor: 1900,
            matchKeywords: ["rockfish", "lingcod", "grouper", "snapper", "scorpionfish", "red", "orange"]
        )
    ]

    static func findByName(_ name: String) -> FishSpeciesInfo? {
        let lower = name.lowercased()
        return all.first {
            $0.commonName.lowercased().contains(lower) || lower.contains($0.commonName.lowercased())
        }
    }
}
