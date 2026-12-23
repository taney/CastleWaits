import Foundation

struct RideCoordinateRecord: Hashable, Sendable {
    var park: ParkID
    var name: String
    var coordinate: GeoCoordinate
    var themeParksEntityID: String?
}

enum CoordinateCatalog {
    static func record(for rideName: String, park: ParkID) -> RideCoordinateRecord? {
        let key = lookupKey(rideName, park: park)
        if let exact = index[key] { return exact }
        let needle = NameNormalizer.normalize(rideName)
        for alias in aliasesByLength where alias.park == park {
            if needle == alias.key || needle.contains(alias.key) {
                return alias.record
            }
            if needle.count >= 10, alias.key.contains(needle) {
                return alias.record
            }
        }
        return nil
    }

    static func record(themeParksEntityID: String) -> RideCoordinateRecord? {
        recordsByEntityID[themeParksEntityID]
    }

    static func coordinate(for ride: Ride) -> GeoCoordinate? {
        if let latitude = ride.latitude, let longitude = ride.longitude,
           GeoCoordinate.isValid(latitude: latitude, longitude: longitude) {
            return GeoCoordinate(latitude: latitude, longitude: longitude)
        }
        if let record = record(themeParksEntityID: ride.id) {
            return record.coordinate
        }
        return record(for: ride.name, park: ride.park)?.coordinate
    }

    static var allRecords: [RideCoordinateRecord] { Array(index.values) }

    private static func lookupKey(_ name: String, park: ParkID) -> String {
        "\(park.rawValue)|\(NameNormalizer.normalize(name))"
    }

    private static let aliasesByLength: [(park: ParkID, key: String, record: RideCoordinateRecord)] = {
        index.values.map { record in
            (record.park, NameNormalizer.normalize(record.name), record)
        }.sorted { $0.key.count > $1.key.count }
    }()

    private static let recordsByEntityID: [String: RideCoordinateRecord] = {
        var map: [String: RideCoordinateRecord] = [:]
        for record in index.values {
            if let id = record.themeParksEntityID { map[id] = record }
        }
        return map
    }()

    private static let index: [String: RideCoordinateRecord] = {
        var map: [String: RideCoordinateRecord] = [:]
        func add(_ park: ParkID, _ names: [String], lat: Double, lon: Double, entityID: String?) {
            let record = RideCoordinateRecord(
                park: park,
                name: names[0],
                coordinate: GeoCoordinate(latitude: lat, longitude: lon),
                themeParksEntityID: entityID
            )
            for name in names {
                map[lookupKey(name, park: park)] = record
            }
        }

        add(.disneyland, ["\"it's a small world\" Holiday", "it's a small world", "it's a small world Holiday"], lat: 33.8144, lon: -117.917782, entityID: "3638ac09-9fce-4a43-8c79-8ebbe17afce2")
        add(.disneyland, ["Adventureland Treehouse inspired by Walt Disney’s Swiss Family Robinson", "Adventureland Treehouse inspired by Walt Disney's Swiss Family Robinson"], lat: 33.811325, lon: -117.920585, entityID: "e27b1db8-9ec9-4f8b-9ca6-fd6377de66ee")
        add(.disneyland, ["Alice in Wonderland"], lat: 33.8133130163, lon: -117.9182459414, entityID: "a07f3110-013e-43bb-a182-e66bb8b5e28d")
        add(.disneyland, ["Astro Orbitor"], lat: 33.812108371, lon: -117.9181900145, entityID: "6c225598-91c9-44a3-95e2-7c423475db61")
        add(.disneyland, ["Autopia"], lat: 33.8124087477, lon: -117.9165033178, entityID: "1da85181-bf0f-4ccc-b98e-243142f7347b")
        add(.disneyland, ["Big Thunder Mountain Railroad"], lat: 33.8124773145, lon: -117.9203568914, entityID: "0de1413a-73ee-46cf-af2e-c491cc7c7d3b")
        add(.disneyland, ["Bluey’s Best Day Ever! at Fantasyland Theatre"], lat: 33.814615, lon: -117.918825, entityID: "888525b0-5a6f-4b8e-9f07-b6a32812b04d")
        add(.disneyland, ["Buzz Lightyear Astro Blasters"], lat: 33.812204, lon: -117.917806, entityID: "88197808-3c56-4198-a5a4-6066541251cf")
        add(.disneyland, ["Casey Jr. Circus Train"], lat: 33.8137301217, lon: -117.9191704019, entityID: "8e686e4c-f3db-4d9c-a185-2d54b1fa8899")
        add(.disneyland, ["Chip 'n' Dale's GADGETcoaster", "Chip n Dale GADGETcoaster", "Gadget's Go Coaster"], lat: 33.815296, lon: -117.919157, entityID: "59647168-d239-4161-8b24-92eb128e96fb")
        add(.disneyland, ["Davy Crockett's Explorer Canoes"], lat: 33.8125062856, lon: -117.9221264816, entityID: "5bd95ae8-181d-449c-8f04-a621e2448961")
        add(.disneyland, ["Disneyland Monorail"], lat: 33.812618, lon: -117.91679, entityID: "56d0bd6d-5106-4420-8f60-0005475c04c3")
        add(.disneyland, ["Disneyland Railroad"], lat: 33.809998, lon: -117.918989, entityID: "e2d460e9-2bef-4613-b126-092ab7cb37e5")
        add(.disneyland, ["Disneyland Railroad - Mickey's Toontown"], lat: 33.814823, lon: -117.918636, entityID: "6a672487-2718-473e-869c-d1a36f54e28c")
        add(.disneyland, ["Disneyland Railroad - New Orleans Square"], lat: 33.811256, lon: -117.921876, entityID: "7f19e65c-6b39-493b-88b3-de3a6537150d")
        add(.disneyland, ["Disneyland Railroad - Tomorrowland"], lat: 33.812369, lon: -117.915996, entityID: "0d4e2297-5a79-43b4-b705-1d0bff828c6d")
        add(.disneyland, ["Disneyland Railroad Main Street, U.S.A. Station", "Disneyland Railroad Main Street USA Station"], lat: 33.809998, lon: -117.918989, entityID: "d252b408-1411-4822-a070-bee8a0ee6480")
        add(.disneyland, ["Donald's Duck Pond"], lat: 33.815232, lon: -117.919019, entityID: "ca32ef8a-ae0d-4c24-bf4f-e59192122e01")
        add(.disneyland, ["Dumbo the Flying Elephant"], lat: 33.8136094534, lon: -117.9188292111, entityID: "cc980e8e-192f-48b6-848c-27784084e54b")
        add(.disneyland, ["Finding Nemo Submarine Voyage"], lat: 33.812618, lon: -117.916947, entityID: "64d44aaa-6857-4693-b24b-bcff6c6dcfa1")
        add(.disneyland, ["Fortune Tellers"], lat: 33.811237, lon: -117.919057, entityID: "c2997e65-6db0-413f-a2db-ee995711d931")
        add(.disneyland, ["Frontierland Shootin' Exposition"], lat: 33.8122300089, lon: -117.919855621, entityID: "835deb74-de54-4d7f-9dc4-dacab90fcb60")
        add(.disneyland, ["Goofy's How-to-Play Yard"], lat: 33.8151987474, lon: -117.9186858237, entityID: "b0eca3d3-a519-47f9-a5a7-9911126da2df")
        add(.disneyland, ["Great Moments with Mr. Lincoln"], lat: 33.810265, lon: -117.918559, entityID: "1b23667a-d8fb-436d-8952-c3e3f2e56d13")
        add(.disneyland, ["Haunted Mansion Holiday", "Haunted Mansion"], lat: 33.811656, lon: -117.921873, entityID: "ff52cb64-c1d5-4feb-9d43-5dbd429bac81")
        add(.disneyland, ["Indiana Jones™ Adventure", "Indiana Jones Adventure"], lat: 33.81130552, lon: -117.9203269, entityID: "2aedc657-1ee2-4545-a1ce-14753f28cc66")
        add(.disneyland, ["Jungle Cruise"], lat: 33.81144, lon: -117.920092, entityID: "1b83fda8-d60e-48e4-9a3d-90ddcbcd1001")
        add(.disneyland, ["King Arthur Carrousel"], lat: 33.813474, lon: -117.918974, entityID: "f7904912-3f08-4563-b99e-fd59f43cc9f2")
        add(.disneyland, ["Mad Tea Party"], lat: 33.8135273725, lon: -117.9184149206, entityID: "e0cfed11-96d7-40f3-907f-5cfed172592a")
        add(.disneyland, ["Main Street Cinema"], lat: 33.810768, lon: -117.918887, entityID: "f5bb0d14-7eee-4ede-9230-eb256ce3664c")
        add(.disneyland, ["Main Street Vehicles"], lat: 33.8102153073, lon: -117.9189620912, entityID: "bcfd1e17-3eab-4203-b597-6257a257d427")
        add(.disneyland, ["Mark Twain Riverboat"], lat: 33.8122772066, lon: -117.9204627872, entityID: "6c30d5b0-8c0a-406f-9258-0b6c55d4a5e4")
        add(.disneyland, ["Matterhorn Bobsleds"], lat: 33.813453, lon: -117.91782, entityID: "faaa8be9-cc1e-4535-ac20-04a535654bd0")
        add(.disneyland, ["Mickey & Minnie's Runaway Railway"], lat: 33.815507, lon: -117.91839, entityID: "cd670bff-81d1-4f34-8676-7bafdf49220a")
        add(.disneyland, ["Millennium Falcon: Smugglers Run", "Millennium Falcon Smugglers Run"], lat: 33.814867, lon: -117.921379, entityID: "b2c2549c-e9da-4fdd-98ea-1dcff596fed7")
        add(.disneyland, ["Minnie's House"], lat: 33.815524801, lon: -117.9189902544, entityID: "c02fb82d-0860-4e95-8c61-899fa594d20e")
        add(.disneyland, ["Mr. Toad's Wild Ride"], lat: 33.8133812161, lon: -117.9187763289, entityID: "9d401ad3-49b2-469f-ac73-93eb429428fb")
        add(.disneyland, ["Opera House - Walt Disney - A Magical Life"], lat: 33.81025839377293, lon: -117.91843056689687, entityID: "6e2af074-3a67-4f38-9bcf-2f5a572c87df")
        add(.disneyland, ["Peter Pan's Flight"], lat: 33.8131949042, lon: -117.9188762605, entityID: "c23af6ba-8515-406a-8a48-d0818ba0bfc9")
        add(.disneyland, ["Pinocchio's Daring Journey"], lat: 33.8132880704, lon: -117.9190900509, entityID: "90ee50d4-7cc9-4824-b29d-2aac801acc29")
        add(.disneyland, ["Pirate's Lair on Tom Sawyer Island"], lat: 33.8116538616, lon: -117.921538353, entityID: "07952343-3498-404b-8337-734de9a185c1")
        add(.disneyland, ["Pirates of the Caribbean"], lat: 33.811387, lon: -117.920819, entityID: "82aeb29b-504a-416f-b13f-f41fa5b766aa")
        add(.disneyland, ["Pixar Short Film Spotlight"], lat: 33.811604, lon: -117.917208, entityID: "526ada11-4688-442b-96d4-4077eac4f988")
        add(.disneyland, ["Roger Rabbit's Car Toon Spin"], lat: 33.815204, lon: -117.918085, entityID: "6ce9cdd1-0a43-459e-83cd-f4cace9cfa7b")
        add(.disneyland, ["Sailing Ship Columbia"], lat: 33.8122772066, lon: -117.9204627872, entityID: "c9e39189-7e99-4e0a-97e0-4a0d5654d257")
        add(.disneyland, ["Sleeping Beauty Castle Walkthrough"], lat: 33.812912, lon: -117.919078, entityID: "90d5a091-478c-4df1-adfe-c605b4005013")
        add(.disneyland, ["Snow White's Enchanted Wish"], lat: 33.8131664471, lon: -117.9190614653, entityID: "4f0053e7-b8db-4833-b02f-35e1c91b4523")
        add(.disneyland, ["Space Mountain"], lat: 33.811548, lon: -117.917056, entityID: "9167db1d-e5e7-46da-a07f-ae30a87bc4c4")
        add(.disneyland, ["Star Tours - The Adventures Continue", "Star Tours The Adventures Continue"], lat: 33.811997, lon: -117.917978, entityID: "cc718d11-fa15-44ee-87d0-ded989ad61bc")
        add(.disneyland, ["Star Wars: Rise of the Resistance", "Star Wars Rise of the Resistance"], lat: 33.813859, lon: -117.923079, entityID: "34b1d70f-11c4-42df-935e-d5582c9f1a8e")
        add(.disneyland, ["Storybook Land Canal Boats"], lat: 33.8136306683, lon: -117.9182008987, entityID: "cb929138-d77a-4dd2-983c-f651bbd1bd92")
        add(.disneyland, ["The Disney Gallery"], lat: 33.810265, lon: -117.918559, entityID: "37858b2a-9c11-4ac6-9f8d-db7fa9088703")
        add(.disneyland, ["The Many Adventures of Winnie the Pooh"], lat: 33.812376, lon: -117.922632, entityID: "52a8ef64-d54c-4974-883f-027c3026e3f1")
        add(.disneyland, ["Tiana's Bayou Adventure"], lat: 33.812245, lon: -117.922802, entityID: "a9076acd-7630-4bad-a8da-e6bd689ddcac")
        add(.disneyland, ["Walt Disney - A Magical Life", "Walt Disney A Magical Life"], lat: 33.810265, lon: -117.918559, entityID: "05b17c11-fd4c-4b85-ab45-3e269dc56559")
        add(.disneyland, ["Walt Disney's Enchanted Tiki Room"], lat: 33.811829, lon: -117.919569, entityID: "106c1e5a-a5e7-42d7-96ab-bc100d8faf71")
        add(.californiaAdventure, ["Animation Academy"], lat: 33.8075587653, lon: -117.9175029695, entityID: "d2aa0987-49a2-45dc-a635-3a8bf7401230")
        add(.californiaAdventure, ["Games of Pixar Pier"], lat: 33.8048925714, lon: -117.9224220894, entityID: "1d24dd7a-372b-4195-8ad0-ba9679d72b08")
        add(.californiaAdventure, ["Golden Zephyr"], lat: 33.8060334617, lon: -117.9222742945, entityID: "10a5fc6f-5ad3-414b-9bdd-e6bae097b6ad")
        add(.californiaAdventure, ["Goofy's Sky School"], lat: 33.8063159054, lon: -117.922805411, entityID: "f44a5072-3cda-4c7c-8574-33ad09d16cca")
        add(.californiaAdventure, ["Grizzly River Run"], lat: 33.807491905, lon: -117.9208812632, entityID: "b1d285a7-2444-4a7c-b7bb-d2d4d6428a85")
        add(.californiaAdventure, ["Guardians of the Galaxy - Mission: BREAKOUT!", "Guardians of the Galaxy Mission BREAKOUT"], lat: 33.8068702058, lon: -117.9171870344, entityID: "b7678dab-5544-48d5-8fdc-c1a0127cfbcd")
        add(.californiaAdventure, ["Incredicoaster"], lat: 33.8046241652, lon: -117.9207961819, entityID: "5d07a2b1-49ca-4de7-9d32-6d08edf69b08")
        add(.californiaAdventure, ["Inside Out Emotional Whirlwind"], lat: 33.805154, lon: -117.922737, entityID: "6d876f4c-c3ff-4ae3-a2d8-d4b831e1039b")
        add(.californiaAdventure, ["Jessie's Critter Carousel"], lat: 33.804635558, lon: -117.9211482245, entityID: "388ad3f1-5cf5-4a9d-8d0e-6dfb817d7822")
        add(.californiaAdventure, ["Jumpin' Jellyfish"], lat: 33.8061414361, lon: -117.92253033, entityID: "c8a4b7b1-c1b2-4dfe-b73c-4e834b4a73db")
        add(.californiaAdventure, ["Luigi's Joy to the Whirl", "Luigi's Rollickin' Roadsters"], lat: 33.805534, lon: -117.918544, entityID: "7a09a2f0-e226-4f3e-86f8-2598ab67ec44")
        add(.californiaAdventure, ["Mater's Jingle Jamboree", "Mater's Junkyard Jamboree"], lat: 33.8062447301, lon: -117.9192481607, entityID: "46097afe-a1ea-4807-93d3-14d14f36e55f")
        add(.californiaAdventure, ["Mickey's PhilharMagic"], lat: 33.80773, lon: -117.918041, entityID: "8f586a2f-cef5-46d3-b822-fd622c4e9e33")
        add(.californiaAdventure, ["Monsters, Inc. Mike & Sulley to the Rescue!", "Monsters Inc Mike & Sulley to the Rescue"], lat: 33.8081215045, lon: -117.9173246541, entityID: "40524fba-5d84-49e7-9204-f493dbe2d5a4")
        add(.californiaAdventure, ["Pixar Pal-A-Round - Swinging", "Pixar Pal-A-Round", "Pixar Pal-A-Round Swinging"], lat: 33.8050267246, lon: -117.922378889, entityID: "528016ef-db24-47fa-a0f2-b6d26d61e29f")
        add(.californiaAdventure, ["Pixar Pal-A-Round – Non-Swinging", "Pixar Pal-A-Round Non-Swinging"], lat: 33.8050267246, lon: -117.922378889, entityID: "4ca6cdbf-4c5f-45bf-b0dc-db83393ec208")
        add(.californiaAdventure, ["Radiator Springs Racers"], lat: 33.8051689198, lon: -117.9186152283, entityID: "c60c768b-3461-465c-8f4f-b44b087506fc")
        add(.californiaAdventure, ["Redwood Creek Challenge Trail"], lat: 33.8069726212, lon: -117.9213787615, entityID: "c9803366-6f37-4406-82af-7692357e3ca9")
        add(.californiaAdventure, ["Silly Symphony Swings"], lat: 33.8056182721, lon: -117.9228962027, entityID: "4f5b28d0-b78e-482b-8e2e-1f90756d6220")
        add(.californiaAdventure, ["Soarin’ Across America", "Soarin' Around the World", "Soarin' Over California", "Soarin Across America"], lat: 33.8082495017, lon: -117.9200000105, entityID: "77f205a4-d482-4d91-a5ff-71e54a086ad2")
        add(.californiaAdventure, ["Sorcerer's Workshop"], lat: 33.8075587653, lon: -117.9175029695, entityID: "44c1f655-25d3-440c-b1a8-db736a12b105")
        add(.californiaAdventure, ["The Bakery Tour"], lat: 33.8060995504, lon: -117.9196897202, entityID: "eb77ee1f-3207-44fd-acfc-d7bc18602007")
        add(.californiaAdventure, ["The Little Mermaid - Ariel's Undersea Adventure", "The Little Mermaid Ariel's Undersea Adventure"], lat: 33.80626, lon: -117.92108, entityID: "e1fbc7a1-2cd1-4282-b373-ac11d9d9d38a")
        add(.californiaAdventure, ["Toy Story Midway Mania!", "Toy Story Midway Mania"], lat: 33.804645, lon: -117.921839, entityID: "86ab3069-110d-49c5-a7e7-29ddf28695a6")
        add(.californiaAdventure, ["Turtle Talk with Crush"], lat: 33.8075587653, lon: -117.9175029695, entityID: "7561bcd8-18ea-4e3f-89d5-c905b7ba3d42")
        add(.californiaAdventure, ["WEB SLINGERS: A Spider-Man Adventure", "WEB SLINGERS A Spider-Man Adventure"], lat: 33.806651, lon: -117.918264, entityID: "2295351d-ce6b-4c04-92d5-5b416372c5b5")
        add(.disneyland, ["Meet Disney Princesses at Royal Hall"], lat: 33.812669, lon: -117.919419, entityID: "33cbbd09-6d93-40d7-b758-9d7b7d3fd2eb")
        add(.disneyland, ["Mickey's House and Meet Mickey Mouse"], lat: 33.8154677877, lon: -117.9191226037, entityID: "5a107a57-9174-4f3f-9be7-625a5d5bb899")
        add(.californiaAdventure, ["World of Color - Season of Light"], lat: 33.80564575, lon: -117.9214083, entityID: "895a5be5-80ec-498e-a2a6-ec42b8ff96f2")
        add(.californiaAdventure, ["World of Color"], lat: 33.80564575, lon: -117.9214083, entityID: "73b3de7c-e39b-4064-9b13-e109e3b684cc")
        add(.californiaAdventure, ["Red Car Trolley"], lat: 33.80772, lon: -117.91895, entityID: nil)
        return map
    }()
}
