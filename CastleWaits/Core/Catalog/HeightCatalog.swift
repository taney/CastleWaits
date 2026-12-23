import Foundation

enum HeightCatalog {
    static func requirement(for rideName: String) -> HeightRequirement {
        let key = NameNormalizer.normalize(rideName)
        if let exact = index[key] { return exact }
        for alias in aliasesByLength {
            if key == alias.key || key.contains(alias.key) {
                return alias.value
            }
        }
        return .any
    }

    static let groupedOrder: [String] = [
        "Any Height",
        "32\" (81 cm)+",
        "35\" (89 cm)+",
        "38\" (97 cm)+",
        "40\" (102 cm)+",
        "42\" (107 cm)+",
        "46\" (117 cm)+",
        "48\" (122 cm)+"
    ]

    private static let aliasesByLength: [(key: String, value: HeightRequirement)] = {
        index
            .map { (key: $0.key, value: $0.value) }
            .sorted { $0.key.count > $1.key.count }
    }()

    private static let index: [String: HeightRequirement] = {
        var map: [String: HeightRequirement] = [:]
        func add(_ names: [String], _ requirement: HeightRequirement) {
            for name in names {
                map[NameNormalizer.normalize(name)] = requirement
            }
        }

        add([
            "Incredicoaster"
        ], HeightRequirement(
            minimumInches: 48, centimeters: 122,
            badge: "48\"+", groupTitle: "48\" (122 cm)+",
            notes: nil
        ))

        add([
            "Indiana Jones Adventure",
            "Indiana Jones Adventure Temple of the Forbidden Eye"
        ], HeightRequirement(
            minimumInches: 46, centimeters: 117,
            badge: "46\"+", groupTitle: "46\" (117 cm)+",
            notes: nil
        ))

        add([
            "Matterhorn Bobsleds",
            "Grizzly River Run",
            "Goofy's Sky School",
            "Redwood Creek Challenge Trail"
        ], HeightRequirement(
            minimumInches: 42, centimeters: 107,
            badge: "42\"+", groupTitle: "42\" (107 cm)+",
            notes: nil
        ))
        map[NameNormalizer.normalize("Redwood Creek Challenge Trail")] = HeightRequirement(
            minimumInches: 42, centimeters: 107,
            badge: "42\"+", groupTitle: "42\" (107 cm)+",
            notes: "42\" (107 cm) applies to the rock wall and zip line. Other trail areas may be available at any height."
        )

        add([
            "Space Mountain",
            "Hyperspace Mountain",
            "Big Thunder Mountain Railroad",
            "Star Wars Rise of the Resistance",
            "Star Tours The Adventures Continue",
            "Star Tours",
            "Tiana's Bayou Adventure",
            "Guardians of the Galaxy Mission BREAKOUT",
            "Guardians of the Galaxy Mission Breakout",
            "Radiator Springs Racers",
            "Soarin' Around the World",
            "Soarin Around the World",
            "Soarin' Across America",
            "Soarin Across America",
            "Soarin' Over California",
            "Soarin Over California",
            "Jumpin' Jellyfish",
            "Jumpin Jellyfish"
        ], HeightRequirement(
            minimumInches: 40, centimeters: 102,
            badge: "40\"+", groupTitle: "40\" (102 cm)+",
            notes: nil
        ))
        map[NameNormalizer.normalize("Silly Symphony Swings")] = HeightRequirement(
            minimumInches: 40, centimeters: 102,
            badge: "40\"+", groupTitle: "40\" (102 cm)+",
            notes: "Tandem swings require 40\" (102 cm). Single swings require 48\" (122 cm)."
        )

        add([
            "Millennium Falcon Smugglers Run"
        ], HeightRequirement(
            minimumInches: 38, centimeters: 97,
            badge: "38\"+", groupTitle: "38\" (97 cm)+",
            notes: nil
        ))

        add([
            "Gadget's Go Coaster",
            "Gadgets Go Coaster",
            "Chip n Dale's GADGETcoaster",
            "Chip n Dale GADGETcoaster",
            "Chip n Dale's Gadget Coaster",
            "GADGETcoaster",
            "Gadget Coaster"
        ], HeightRequirement(
            minimumInches: 35, centimeters: 89,
            badge: "35\"+", groupTitle: "35\" (89 cm)+",
            notes: nil
        ))

        add([
            "Autopia",
            "Luigi's Rollickin' Roadsters",
            "Luigi's Rollickin Roadsters",
            "Luigi's Joy to the Whirl",
            "Mater's Junkyard Jamboree",
            "Mater's Jingle Jamboree"
        ], HeightRequirement(
            minimumInches: 32, centimeters: 81,
            badge: "32\"+", groupTitle: "32\" (81 cm)+",
            notes: nil
        ))
        map[NameNormalizer.normalize("Autopia")] = HeightRequirement(
            minimumInches: 32, centimeters: 81,
            badge: "32\"+", groupTitle: "32\" (81 cm)+",
            notes: "32\" (81 cm) to ride with a companion 54\" (137 cm) or taller. 54\" to ride alone."
        )

        let anyNames = [
            "Haunted Mansion", "Haunted Mansion Holiday",
            "Pirates of the Caribbean", "Jungle Cruise", "Peter Pan's Flight",
            "Alice in Wonderland", "Snow White's Enchanted Wish", "Snow White's Scary Adventures",
            "Pinocchio's Daring Journey", "Mr. Toad's Wild Ride", "Dumbo the Flying Elephant",
            "Casey Jr. Circus Train", "Storybook Land Canal Boats", "Mad Tea Party",
            "King Arthur Carrousel", "it's a small world", "it's a small world Holiday",
            "Roger Rabbit's Car Toon Spin", "Mickey & Minnie's Runaway Railway",
            "Buzz Lightyear Astro Blasters", "Finding Nemo Submarine Voyage", "Astro Orbitor",
            "Disneyland Railroad", "Disneyland Monorail", "Mark Twain Riverboat",
            "Sailing Ship Columbia", "Davy Crockett's Explorer Canoes",
            "The Many Adventures of Winnie the Pooh", "Many Adventures of Winnie the Pooh",
            "WEB SLINGERS A Spider-Man Adventure", "Toy Story Midway Mania",
            "Monsters Inc Mike & Sulley to the Rescue",
            "The Little Mermaid Ariel's Undersea Adventure",
            "Inside Out Emotional Whirlwind", "Jessie's Critter Carousel",
            "Pixar Pal-A-Round", "Pixar Pal-A-Round Swinging", "Pixar Pal-A-Round Non-Swinging",
            "Golden Zephyr", "Red Car Trolley",
            "Walt Disney's Enchanted Tiki Room", "Sleeping Beauty Castle Walkthrough",
            "Adventureland Treehouse inspired by Walt Disney's Swiss Family Robinson",
            "Pirate's Lair on Tom Sawyer Island", "Main Street Vehicles",
            "Great Moments with Mr. Lincoln", "Walt Disney A Magical Life"
        ]
        add(anyNames, .any)
        return map
    }()
}
