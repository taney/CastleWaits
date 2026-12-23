import Foundation

enum LandCatalog {
    static func land(for rideName: String, park: ParkID, queueTimesLand: String? = nil) -> String {
        if let queueTimesLand, !queueTimesLand.isEmpty, queueTimesLand.lowercased() != "christmas" {
            return queueTimesLand
        }
        let key = NameNormalizer.normalize(rideName)
        if let exact = index[key] { return exact }
        for alias in aliasesByLength where key.contains(alias.key) {
            return alias.value
        }
        return park == .disneyland ? "Disneyland Park" : "Disney California Adventure"
    }

    private static let aliasesByLength: [(key: String, value: String)] = {
        index.map { ($0.key, $0.value) }.sorted { $0.key.count > $1.key.count }
    }()

    private static let index: [String: String] = {
        var map: [String: String] = [:]
        func add(_ land: String, _ names: [String]) {
            for name in names { map[NameNormalizer.normalize(name)] = land }
        }

        add("Main Street, U.S.A.", [
            "Disneyland Railroad", "Main Street Vehicles", "Great Moments with Mr. Lincoln",
            "Main Street Cinema", "The Disney Gallery", "Walt Disney A Magical Life"
        ])
        add("Adventureland", [
            "Indiana Jones Adventure", "Jungle Cruise", "Walt Disney's Enchanted Tiki Room",
            "Adventureland Treehouse inspired by Walt Disney's Swiss Family Robinson"
        ])
        add("New Orleans Square", ["Haunted Mansion", "Haunted Mansion Holiday", "Pirates of the Caribbean"])
        add("Bayou Country", [
            "Tiana's Bayou Adventure", "The Many Adventures of Winnie the Pooh",
            "Davy Crockett's Explorer Canoes"
        ])
        add("Frontierland", [
            "Big Thunder Mountain Railroad", "Mark Twain Riverboat", "Sailing Ship Columbia",
            "Pirate's Lair on Tom Sawyer Island", "Frontierland Shootin' Exposition"
        ])
        add("Fantasyland", [
            "Matterhorn Bobsleds", "it's a small world", "it's a small world Holiday",
            "Peter Pan's Flight", "Alice in Wonderland", "Snow White's Enchanted Wish",
            "Pinocchio's Daring Journey", "Mr. Toad's Wild Ride", "Dumbo the Flying Elephant",
            "Casey Jr. Circus Train", "Storybook Land Canal Boats", "Mad Tea Party",
            "King Arthur Carrousel", "Sleeping Beauty Castle Walkthrough"
        ])
        add("Mickey's Toontown", [
            "Mickey & Minnie's Runaway Railway", "Roger Rabbit's Car Toon Spin",
            "Chip 'n' Dale's GADGETcoaster", "Gadget's Go Coaster", "Minnie's House",
            "Donald's Duck Pond", "Goofy's How-to-Play Yard"
        ])
        add("Star Wars: Galaxy's Edge", [
            "Star Wars Rise of the Resistance", "Millennium Falcon Smugglers Run"
        ])
        add("Tomorrowland", [
            "Space Mountain", "Star Tours The Adventures Continue", "Buzz Lightyear Astro Blasters",
            "Finding Nemo Submarine Voyage", "Astro Orbitor", "Autopia", "Disneyland Monorail"
        ])

        add("Buena Vista Street", ["Red Car Trolley"])
        add("Hollywood Land", [
            "Mickey's PhilharMagic", "Monsters Inc Mike & Sulley to the Rescue",
            "Animation Academy", "Sorcerer's Workshop", "Turtle Talk with Crush"
        ])
        add("Avengers Campus", [
            "Guardians of the Galaxy Mission BREAKOUT", "WEB SLINGERS A Spider-Man Adventure"
        ])
        add("Cars Land", [
            "Radiator Springs Racers", "Luigi's Rollickin' Roadsters", "Luigi's Joy to the Whirl",
            "Mater's Junkyard Jamboree", "Mater's Jingle Jamboree"
        ])
        add("Grizzly Peak", ["Grizzly River Run", "Soarin' Around the World", "Soarin' Across America", "Redwood Creek Challenge Trail"])
        add("Pixar Pier", [
            "Incredicoaster", "Toy Story Midway Mania", "Inside Out Emotional Whirlwind",
            "Jessie's Critter Carousel", "Pixar Pal-A-Round", "Games of Pixar Pier"
        ])
        add("Paradise Gardens Park", [
            "Goofy's Sky School", "Silly Symphony Swings", "Jumpin' Jellyfish", "Golden Zephyr",
            "The Little Mermaid Ariel's Undersea Adventure"
        ])
        add("San Fransokyo Square", ["The Bakery Tour"])
        return map
    }()
}
