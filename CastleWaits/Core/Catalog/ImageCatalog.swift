import Foundation

struct RideImageRecord: Hashable, Sendable {
    var wikipediaTitle: String
    var fallbackURL: URL?
}

enum ImageCatalog {
    static func record(for rideName: String) -> RideImageRecord? {
        let key = NameNormalizer.normalize(rideName)
        if let exact = index[key] { return exact }
        for alias in aliasesByLength where key.contains(alias.key) {
            return alias.value
        }
        return nil
    }

    static func wikipediaSummaryURL(for title: String) -> URL? {
        let encoded = title.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? title
        return URL(string: "https://en.wikipedia.org/api/rest_v1/page/summary/\(encoded)")
    }

    private static let aliasesByLength: [(key: String, value: RideImageRecord)] = {
        index.map { ($0.key, $0.value) }.sorted { $0.key.count > $1.key.count }
    }()

    private static func rec(_ title: String, _ url: String?) -> RideImageRecord {
        RideImageRecord(wikipediaTitle: title, fallbackURL: url.flatMap(URL.init(string:)))
    }

    private static let index: [String: RideImageRecord] = {
        var map: [String: RideImageRecord] = [:]
        func add(_ names: [String], _ record: RideImageRecord) {
            for name in names { map[NameNormalizer.normalize(name)] = record }
        }

        add(["Space Mountain", "Hyperspace Mountain"], rec(
            "Space_Mountain_(Disneyland)",
            "https://upload.wikimedia.org/wikipedia/commons/d/d5/Space_Mountain%2C_Disneyland.jpg"
        ))
        add(["Big Thunder Mountain Railroad"], rec(
            "Big_Thunder_Mountain_Railroad",
            "https://upload.wikimedia.org/wikipedia/commons/1/1e/Big_Thunder_Mountain_Railroad_2.jpg"
        ))
        add(["Indiana Jones Adventure"], rec(
            "Indiana_Jones_Adventure",
            "https://upload.wikimedia.org/wikipedia/en/8/89/Disneyland_Indiana_Jones_Attraction_Poster.jpg"
        ))
        add(["Matterhorn Bobsleds"], rec(
            "Matterhorn_Bobsleds",
            "https://upload.wikimedia.org/wikipedia/commons/4/4c/Matterhorndisney.jpg"
        ))
        add(["Haunted Mansion", "Haunted Mansion Holiday"], rec(
            "Haunted_Mansion",
            "https://upload.wikimedia.org/wikipedia/commons/c/c2/Haunted_Mansion_Exterior.JPG"
        ))
        add(["Pirates of the Caribbean"], rec(
            "Pirates_of_the_Caribbean_(attraction)",
            "https://upload.wikimedia.org/wikipedia/commons/f/f3/Pirates_of_the_Caribbean_%28attraction%29_logo.svg"
        ))
        add(["Jungle Cruise"], rec(
            "Jungle_Cruise",
            "https://upload.wikimedia.org/wikipedia/commons/5/5b/Disneyland_park_-_Anaheim_Los_Angeles_California_USA_%289894255866%29.jpg"
        ))
        add(["Star Wars Rise of the Resistance"], rec(
            "Star_Wars:_Rise_of_the_Resistance",
            "https://upload.wikimedia.org/wikipedia/commons/0/0a/Rise_of_the_Resistance.jpg"
        ))
        add(["Millennium Falcon Smugglers Run"], rec(
            "Millennium_Falcon:_Smugglers_Run",
            "https://upload.wikimedia.org/wikipedia/commons/7/7d/Galaxy%27s_Edge%2C_Disneyland.jpg"
        ))
        add(["Star Tours The Adventures Continue", "Star Tours"], rec(
            "Star_Tours:_The_Adventures_Continue",
            "https://upload.wikimedia.org/wikipedia/commons/f/f0/Tokyo_Disneyland_Star_Tours_The_Adventures_Continue_%2853442168354%29.jpg"
        ))
        add(["Tiana's Bayou Adventure"], rec(
            "Tiana's_Bayou_Adventure",
            "https://upload.wikimedia.org/wikipedia/commons/7/7b/Tiana%27s_Bayou_Adventure_logo.svg"
        ))
        add(["Mickey & Minnie's Runaway Railway", "Mickey and Minnie's Runaway Railway"], rec(
            "Mickey_&_Minnie's_Runaway_Railway",
            "https://upload.wikimedia.org/wikipedia/commons/a/ab/Mickey_%26_Minnie%27s_Runaway_Railway_logo.svg"
        ))
        add(["it's a small world", "it's a small world Holiday"], rec(
            "It's_a_Small_World",
            "https://upload.wikimedia.org/wikipedia/commons/7/7f/It%27s_a_Small_World_logo.svg"
        ))
        add(["Peter Pan's Flight"], rec(
            "Peter_Pan's_Flight",
            "https://upload.wikimedia.org/wikipedia/commons/1/15/Dlp_peter_pan.jpg"
        ))
        add(["Alice in Wonderland"], rec(
            "Alice_in_Wonderland_(Disneyland_attraction)",
            "https://upload.wikimedia.org/wikipedia/commons/9/9e/Alice_in_Wonderland_Dark_Ride.JPG"
        ))
        add(["Dumbo the Flying Elephant"], rec(
            "Dumbo_the_Flying_Elephant",
            "https://upload.wikimedia.org/wikipedia/commons/9/90/Dumbo_the_Flying_Elephant_logo.svg"
        ))
        add(["Mad Tea Party"], rec(
            "Mad_Tea_Party",
            "https://upload.wikimedia.org/wikipedia/commons/8/80/TeacupsMadTeaParty_wb.jpg"
        ))
        add(["King Arthur Carrousel"], rec(
            "King_Arthur_Carrousel",
            "https://upload.wikimedia.org/wikipedia/commons/9/94/King_Arthur_Carrousel.jpg"
        ))
        add(["Casey Jr. Circus Train"], rec(
            "Casey_Jr._Circus_Train",
            "https://upload.wikimedia.org/wikipedia/commons/5/59/CaseyJrCircusTrain_at_Disneyland.JPG"
        ))
        add(["Storybook Land Canal Boats"], rec(
            "Storybook_Land_Canal_Boats",
            "https://upload.wikimedia.org/wikipedia/commons/e/e8/Storybook_Land_Entrance.JPG"
        ))
        add(["Mr. Toad's Wild Ride"], rec(
            "Mr._Toad's_Wild_Ride",
            "https://upload.wikimedia.org/wikipedia/commons/4/47/Mr_Toad%27s_Wild_Ride.JPG"
        ))
        add(["Pinocchio's Daring Journey"], rec(
            "Pinocchio's_Daring_Journey",
            "https://upload.wikimedia.org/wikipedia/commons/3/31/Pinocchio%27s_Daring_Journey.jpg"
        ))
        add(["Snow White's Enchanted Wish"], rec(
            "Snow_White's_Enchanted_Wish",
            "https://upload.wikimedia.org/wikipedia/commons/8/81/Snow_White%27s_Enchanted_Wish_%28Disneyland%29_1.jpg"
        ))
        add(["Roger Rabbit's Car Toon Spin"], rec(
            "Roger_Rabbit's_Car_Toon_Spin",
            "https://upload.wikimedia.org/wikipedia/commons/f/fc/Roger_Rabbit%27s_Car_Toon_Spin_sign_at_Disneyland.jpg"
        ))
        add(["Chip 'n' Dale's GADGETcoaster", "Gadget's Go Coaster"], rec(
            "Gadget's_Go_Coaster",
            "https://upload.wikimedia.org/wikipedia/commons/0/04/Chip_%27n%27_Dale%27s_Gadget_Coaster.jpg"
        ))
        add(["Buzz Lightyear Astro Blasters"], rec(
            "Buzz_Lightyear_Astro_Blasters",
            "https://upload.wikimedia.org/wikipedia/commons/2/2c/Magic_Kingdom_171_%288209375869%29.jpg"
        ))
        add(["Finding Nemo Submarine Voyage"], rec(
            "Finding_Nemo_Submarine_Voyage",
            "https://upload.wikimedia.org/wikipedia/commons/a/a5/Disneyland_2_2015-01-11.JPG"
        ))
        add(["Astro Orbitor"], rec(
            "Astro_Orbitor",
            "https://upload.wikimedia.org/wikipedia/commons/d/dd/Dlp_astro_orbitor.jpg"
        ))
        add(["Autopia"], rec(
            "Autopia",
            "https://upload.wikimedia.org/wikipedia/commons/8/8a/Autopia_at_Disneyland%2C_Nov_2005_-_DL05_039.jpg"
        ))
        add(["Disneyland Railroad"], rec(
            "Disneyland_Railroad",
            "https://upload.wikimedia.org/wikipedia/en/6/6b/Disneyland_Railroad_Poster.png"
        ))
        add(["Disneyland Monorail"], rec(
            "Disneyland_Monorail_System",
            "https://upload.wikimedia.org/wikipedia/commons/0/0d/Disneyland_Mark_VII_Monorail_Red.jpg"
        ))
        add(["Mark Twain Riverboat"], rec(
            "Mark_Twain_Riverboat",
            "https://upload.wikimedia.org/wikipedia/commons/0/08/Mark_Twain_Riverboat%2C_Disneyland.jpg"
        ))
        add(["Sailing Ship Columbia"], rec(
            "Sailing_Ship_Columbia",
            "https://upload.wikimedia.org/wikipedia/en/b/bb/Disneyland_Columbia_Poster.png"
        ))
        add(["Davy Crockett's Explorer Canoes"], rec(
            "Davy_Crockett's_Explorer_Canoes",
            "https://upload.wikimedia.org/wikipedia/commons/0/07/Davy_Crockett%27s_Explorer_Canoes_sign%2C_Disneyland%2C_2026.jpg"
        ))
        add(["The Many Adventures of Winnie the Pooh"], rec(
            "The_Many_Adventures_of_Winnie_the_Pooh_(attraction)",
            "https://upload.wikimedia.org/wikipedia/commons/c/c9/Winnie_the_Pooh_ride_sign_at_Disneyland.jpg"
        ))
        add(["Sleeping Beauty Castle Walkthrough"], rec(
            "Sleeping_Beauty_Castle",
            "https://upload.wikimedia.org/wikipedia/commons/b/bd/Sleeping_Beauty_Castle_-_February_2024.png"
        ))
        add(["Walt Disney's Enchanted Tiki Room"], rec(
            "Walt_Disney's_Enchanted_Tiki_Room",
            "https://upload.wikimedia.org/wikipedia/en/6/6f/Walt_Disney%27s_Enchanted_Tiki_Room_Poster.png"
        ))
        add(["Adventureland Treehouse inspired by Walt Disney's Swiss Family Robinson"], rec(
            "Tarzan's_Treehouse",
            "https://upload.wikimedia.org/wikipedia/commons/9/9e/Tarzan%27s_Treehouse_Entrance_Sign.JPG"
        ))
        add(["Pirate's Lair on Tom Sawyer Island"], rec(
            "Tom_Sawyer_Island",
            "https://upload.wikimedia.org/wikipedia/commons/c/cd/Tom_Sawyer_Island%2C_Disneyland.jpg"
        ))
        add(["Incredicoaster"], rec(
            "Incredicoaster",
            "https://upload.wikimedia.org/wikipedia/commons/6/6f/Ride_Loading_Area.jpg"
        ))
        add(["Guardians of the Galaxy Mission BREAKOUT"], rec(
            "Guardians_of_the_Galaxy_–_Mission:_Breakout!",
            "https://upload.wikimedia.org/wikipedia/en/1/10/Guardians_of_the_Galaxy_%E2%80%93_Mission_Breakout%21_Logo.jpg"
        ))
        add(["Radiator Springs Racers"], rec(
            "Radiator_Springs_Racers",
            "https://upload.wikimedia.org/wikipedia/commons/7/79/Radiator_Springs_Racers_at_Cars_Land.jpg"
        ))
        add(["Soarin' Around the World", "Soarin' Across America", "Soarin' Over California"], rec(
            "Soarin'",
            "https://upload.wikimedia.org/wikipedia/commons/8/80/Soarin%27_Over_California.jpg"
        ))
        add(["Grizzly River Run"], rec(
            "Grizzly_River_Run",
            "https://upload.wikimedia.org/wikipedia/commons/9/9a/Grizzly_river_dca.JPG"
        ))
        add(["Goofy's Sky School"], rec(
            "Goofy's_Sky_School",
            "https://upload.wikimedia.org/wikipedia/commons/7/7d/Goofys_Sky_School_entrance.jpg"
        ))
        add(["Toy Story Midway Mania"], rec(
            "Toy_Story_Midway_Mania!",
            "https://upload.wikimedia.org/wikipedia/commons/d/d6/Toy_Story_Mania%21_logo.svg"
        ))
        add(["WEB SLINGERS A Spider-Man Adventure"], rec(
            "Web_Slingers:_A_Spider-Man_Adventure",
            "https://upload.wikimedia.org/wikipedia/commons/d/d4/Disney_California_Adventure_%2851242306845%29.jpg"
        ))
        add(["The Little Mermaid Ariel's Undersea Adventure"], rec(
            "The_Little_Mermaid:_Ariel's_Undersea_Adventure",
            "https://upload.wikimedia.org/wikipedia/commons/d/db/Under_the_Sea_~_Journey_of_the_Little_Mermaid_logo.svg"
        ))
        add(["Monsters Inc Mike & Sulley to the Rescue"], rec(
            "Monsters,_Inc._Mike_&_Sulley_to_the_Rescue!",
            "https://upload.wikimedia.org/wikipedia/commons/8/8a/Monsters%2C_Inc._Mike_%26_Sulley_to_the_Rescue%21.jpg"
        ))
        add(["Pixar Pal-A-Round"], rec(
            "Pixar_Pal-A-Round",
            "https://upload.wikimedia.org/wikipedia/commons/7/73/Pixar_Pal-A-Round_2019.jpg"
        ))
        add(["Inside Out Emotional Whirlwind"], rec(
            "Inside_Out_Emotional_Whirlwind",
            "https://upload.wikimedia.org/wikipedia/en/b/b8/Pixar_Pier_Logo.png"
        ))
        add(["Jessie's Critter Carousel"], rec(
            "Jessie's_Critter_Carousel",
            "https://upload.wikimedia.org/wikipedia/commons/8/80/Jessie%27s_Critter_Carousel_1.jpg"
        ))
        add(["Golden Zephyr"], rec(
            "Golden_Zephyr",
            "https://upload.wikimedia.org/wikipedia/commons/2/25/Golden_Zephyr_from_Jellyfish.jpg"
        ))
        add(["Jumpin' Jellyfish"], rec(
            "Jumpin'_Jellyfish",
            "https://upload.wikimedia.org/wikipedia/commons/5/5f/Jumpin_Jellyfish_sign.jpg"
        ))
        add(["Silly Symphony Swings"], rec(
            "Silly_Symphony_Swings",
            "https://upload.wikimedia.org/wikipedia/commons/c/ce/Silly_Symphony_Swings.jpg"
        ))
        add(["Luigi's Rollickin' Roadsters", "Luigi's Joy to the Whirl"], rec(
            "Luigi's_Rollickin'_Roadsters",
            "https://upload.wikimedia.org/wikipedia/en/9/9b/Luigi%27s_Rollickin%27_Roadsters_Logo.jpg"
        ))
        add(["Mater's Junkyard Jamboree", "Mater's Jingle Jamboree"], rec(
            "Mater's_Junkyard_Jamboree",
            "https://upload.wikimedia.org/wikipedia/en/b/b8/Cars_Land_logo.png"
        ))
        add(["Mickey's PhilharMagic"], rec(
            "Mickey's_PhilharMagic",
            "https://upload.wikimedia.org/wikipedia/en/c/c5/Tokyo_Disneyland_Mickeys_Philhar_Magic.jpg"
        ))
        add(["Redwood Creek Challenge Trail"], rec(
            "Redwood_Creek_Challenge_Trail",
            "https://upload.wikimedia.org/wikipedia/commons/a/a3/Redwood_Creek_Challenge_trail_sign.jpg"
        ))
        add(["Red Car Trolley"], rec(
            "Red_Car_Trolley",
            "https://upload.wikimedia.org/wikipedia/commons/6/60/Disney_California_Adventure_Red_Car_Trolley.jpg"
        ))
        add(["Turtle Talk with Crush"], rec(
            "Turtle_Talk_with_Crush",
            "https://upload.wikimedia.org/wikipedia/commons/5/5f/Turtle_Talk_with_Crush_logo.svg"
        ))
        add(["Animation Academy"], rec(
            "Animation_Academy",
            "https://upload.wikimedia.org/wikipedia/commons/f/f1/Animation_Academy.jpg"
        ))
        return map
    }()
}
