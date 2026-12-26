import XCTest
@testable import UDDF

final class ProfileDataSerializationTests: XCTestCase {

    func testRoundTrip() throws {
        let generator = Generator(name: "TestApp")
        let gasDefs = GasDefinitions(mix: [
            Mix(id: "mix1", name: "Air", o2: 0.21),
            Mix(id: "mix2", name: "EAN32", o2: 0.32)
        ])

        let tankDataArray = [
            TankData(
                link: Link(ref: "mix1"),
                tankvolume: Volume(liters: 12.0),
                tankpressurebegin: Pressure(bar: 200),
                tankpressureend: Pressure(bar: 60)
            ),
            TankData(
                link: Link(ref: "mix2"),
                tankvolume: Volume(liters: 11.0),
                tankpressurebegin: Pressure(bar: 200),
                tankpressureend: Pressure(bar: 180)
            )
        ]

        let informationBeforeDive = InformationBeforeDive(
            link: [Link(ref: "diver1"), Link(ref: "site1")],
            airtemperature: Temperature(celsius: 28),
            alcoholbeforedive: AlcoholBeforeDive(drink: [
                Drink(name: "Wine", periodicallytaken: "no", timespanbeforedive: Duration(hours: 3))
            ]),
            altitude: Altitude(meters: 500),
            apparatus: .openScuba,
            divenumber: 42,
            divenumberofday: 2,
            internaldivenumber: 123,
            equipmentused: EquipmentUsed(leadquantity: 3.5),
            exercisebeforedive: .light,
            medicationbeforedive: MedicationBeforeDive(medicine: [
                Medicine(id: "med1", name: "Vitamin C", periodicallytaken: "yes")
            ]),
            nosuit: NoSuit(),
            platform: .charterBoat,
            stateofrestbeforedive: .rested,
            surfacepressure: Pressure(bar: 0.95),
            tripmembership: "trip-2025"
        )

        let informationAfterDive = InformationAfterDive(
            anysymptoms: "None",
            averagedepth: Depth(meters: 18),
            current: .mildCurrent,
            desaturationtime: Duration(hours: 12),
            diveduration: Duration(minutes: 45),
            diveplan: .diveComputer,
            divetable: .padi,
            equipmentmalfunction: EquipmentMalfunction.none,
            globalalarmsgiven: GlobalAlarmsGiven(globalalarm: ["ascent-warning-too-long"]),
            greatestdepth: Depth(meters: 30),
            highestpo2: Pressure(bar: 1.3),
            hyperbaricfacilitytreatment: HyperbaricFacilityTreatment(
                numberofrecompressiontreatments: 1
            ),
            lowesttemperature: Temperature(celsius: 20),
            noflighttime: Duration(hours: 20),
            observations: "Manta rays",
            pressuredrop: Pressure(bar: 150),
            problems: "Minor mask leak",
            program: .recreation,
            rating: Rating(ratingvalue: 9),
            surfaceintervalafterdive: Duration(hours: 2),
            thermalcomfort: .comfortable,
            visibility: Depth(meters: 25),
            workload: .light
        )

        let dive = Dive(
            id: "dive1",
            informationbeforedive: informationBeforeDive,
            samples: Samples(waypoint: [
                Waypoint(
                    depth: Depth(meters: 6),
                    divetime: Duration(minutes: 5),
                    measuredpo2: [MeasuredPO2(bar: 1.18)],
                    tankpressure: [TankPressure(bar: 200)]
                ),
                Waypoint(
                    depth: Depth(meters: 30),
                    divetime: Duration(minutes: 25),
                    measuredpo2: [
                        MeasuredPO2(bar: 1.2, ref: "sensor-1"),
                        MeasuredPO2(bar: 1.22, ref: "sensor-2")
                    ],
                    tankpressure: [
                        TankPressure(bar: 170, ref: "backgas"),
                        TankPressure(bar: 110, ref: "stage")
                    ]
                )
            ]),
            tankdata: tankDataArray,
            informationafterdive: informationAfterDive
        )

        let repetitionGroup = RepetitionGroup(dive: [dive])
        let profileData = ProfileData(repetitiongroup: [repetitionGroup])

        var document = UDDFDocument(version: "3.2.1", generator: generator)
        document.gasdefinitions = gasDefs
        document.profiledata = profileData

        let xmlData = try UDDFSerialization.write(document, prettyPrinted: true)
        let reparsed = try UDDFSerialization.parse(xmlData)

        let reparsedDive = reparsed.profiledata?.repetitiongroup?.first?.dive?.first

        // TankData
        XCTAssertEqual(reparsedDive?.tankdata?.count, 2)
        let reparsedTank1 = reparsedDive?.tankdata?[0]
        XCTAssertEqual(reparsedTank1?.link?.ref, "mix1")
        XCTAssertEqual(reparsedTank1?.tankvolume?.cubicMeters ?? 0, 0.012)

        // InformationBeforeDive
        let reparsedBefore = reparsedDive?.informationbeforedive
        XCTAssertEqual(reparsedBefore?.link?.count, 2)
        XCTAssertEqual(reparsedBefore?.altitude?.meters, 500)
        XCTAssertNotNil(reparsedBefore?.alcoholbeforedive)
        XCTAssertEqual(reparsedBefore?.apparatus, .openScuba)
        XCTAssertEqual(reparsedBefore?.divenumber, 42)

        // Samples
        let reparsedWaypoints = reparsedDive?.samples?.waypoint
        XCTAssertEqual(reparsedWaypoints?.count, 2)
        XCTAssertEqual(reparsedWaypoints?[0].measuredpo2, [MeasuredPO2(bar: 1.18)])
        XCTAssertEqual(reparsedWaypoints?[0].tankpressure, [TankPressure(bar: 200)])
        XCTAssertEqual(reparsedWaypoints?[1].measuredpo2, [
            MeasuredPO2(bar: 1.2, ref: "sensor-1"),
            MeasuredPO2(bar: 1.22, ref: "sensor-2")
        ])
        XCTAssertEqual(reparsedWaypoints?[1].tankpressure, [
            TankPressure(bar: 170, ref: "backgas"),
            TankPressure(bar: 110, ref: "stage")
        ])

        // InformationAfterDive
        let reparsedAfter = reparsedDive?.informationafterdive
        XCTAssertEqual(reparsedAfter?.anysymptoms, "None")
        XCTAssertEqual(reparsedAfter?.current, .mildCurrent)
        XCTAssertEqual(reparsedAfter?.diveplan, .diveComputer)
        XCTAssertEqual(reparsedAfter?.rating?.ratingvalue, 9)
        XCTAssertEqual(reparsedAfter?.program, .recreation)

        // <equipmentused> belongs to <informationbeforedive> per the XSD.
        XCTAssertEqual(reparsedBefore?.equipmentused?.leadquantity, 3.5)

        // Writer emits <program> under <informationafterdive> (its XSD location),
        // not under <informationbeforedive> where older uddf-swift releases placed it.
        let xmlString = String(data: xmlData, encoding: .utf8) ?? ""
        if let beforeStart = xmlString.range(of: "<informationbeforedive>"),
           let beforeEnd = xmlString.range(of: "</informationbeforedive>", range: beforeStart.upperBound..<xmlString.endIndex) {
            let beforeBlock = xmlString[beforeStart.lowerBound..<beforeEnd.upperBound]
            XCTAssertFalse(beforeBlock.contains("<program>"),
                           "<program> must not appear inside <informationbeforedive> per the XSD")
            XCTAssertTrue(beforeBlock.contains("<equipmentused>"),
                          "<equipmentused> must appear inside <informationbeforedive> per the XSD")
        } else {
            XCTFail("Expected <informationbeforedive> in serialized XML")
        }
    }

    // MARK: - Attributed waypoint scalars round-trip

    /// `<alarm>`, `<batterychargecondition>`, `<setpo2>`, and `<gradientfactor>`
    /// each carry an attribute in the XSD. This verifies those attributes survive
    /// a write -> parse cycle instead of being dropped.
    func testWaypointAttributedScalarsRoundTrip() throws {
        let generator = Generator(name: "TestApp")

        let waypoint = Waypoint(
            alarm: [Alarm("ascent", level: 2.5)],
            batterychargecondition: [BatteryChargeCondition(3.6, deviceref: "dc1", tankref: "tank1")],
            depth: Depth(meters: 18),
            divetime: Duration(minutes: 12),
            gradientfactor: GradientFactor(0.72, tissue: 5),
            setpo2: SetPO2(pascals: 130_000, setby: .computer)
        )

        let dive = Dive(id: "dive1", samples: Samples(waypoint: [waypoint]))
        let profileData = ProfileData(repetitiongroup: [RepetitionGroup(dive: [dive])])

        var document = UDDFDocument(version: "3.2.3", generator: generator)
        document.profiledata = profileData

        let xmlData = try UDDFSerialization.write(document, prettyPrinted: true)
        let xmlString = String(data: xmlData, encoding: .utf8) ?? ""

        // The attributes must actually be emitted on their elements.
        XCTAssertTrue(xmlString.contains("level=\"2.5\""), "alarm/@level missing from output")
        XCTAssertTrue(xmlString.contains("deviceref=\"dc1\""), "batterychargecondition/@deviceref missing")
        XCTAssertTrue(xmlString.contains("tankref=\"tank1\""), "batterychargecondition/@tankref missing")
        XCTAssertTrue(xmlString.contains("tissue=\"5\""), "gradientfactor/@tissue missing")
        XCTAssertTrue(xmlString.contains("setby=\"computer\""), "setpo2/@setby missing")

        // ...and survive a re-parse with both value and attribute intact.
        let reparsed = try UDDFSerialization.parse(xmlData)
        let wp = reparsed.profiledata?.repetitiongroup?.first?.dive?.first?.samples?.waypoint?.first

        XCTAssertEqual(wp?.alarm.first?.value, "ascent")
        XCTAssertEqual(wp?.alarm.first?.level, 2.5)
        XCTAssertEqual(wp?.batterychargecondition.first?.value, 3.6)
        XCTAssertEqual(wp?.batterychargecondition.first?.deviceref, "dc1")
        XCTAssertEqual(wp?.batterychargecondition.first?.tankref, "tank1")
        XCTAssertEqual(wp?.gradientfactor?.value, 0.72)
        XCTAssertEqual(wp?.gradientfactor?.tissue, 5)
        XCTAssertEqual(wp?.setpo2?.pascals, 130_000)
        XCTAssertEqual(wp?.setpo2?.setby, .computer)
    }

    /// Guardrail for the hand-written `Waypoint.init(from:)`/`encode(to:)`.
    ///
    /// Every field is populated with a distinctive value and the whole waypoint
    /// is compared after a write/parse round-trip. If a field is ever added to
    /// the struct but dropped from the decode or encode list (the fragility that
    /// caused the dropped-attribute bug), this equality check fails loudly.
    func testWaypointEveryFieldRoundTrips() throws {
        let generator = Generator(name: "TestApp")

        let waypoint = Waypoint(
            alarm: [Alarm("deco", level: 3)],
            batterychargecondition: [BatteryChargeCondition(3.6, deviceref: "dc1", tankref: "tank1")],
            bodytemperature: Temperature(kelvin: 305),
            calculatedpo2: Pressure(pascals: 121_000),
            cns: 0.5,
            decostop: DecoStop(kind: .mandatory, decodepth: 3, duration: 180),
            depth: Depth(meters: 18),
            divemode: DiveMode(type: .openCircuit),
            divetime: Duration(seconds: 720),
            gradientfactor: GradientFactor(0.75, tissue: 5),
            heading: 270,
            heartrate: 1.25,
            measuredpo2: [MeasuredPO2(pascals: 131_000, ref: "sensor1")],
            nodecotime: Duration(seconds: 300),
            otu: 1.5,
            pulserate: 1.5,
            remainingbottomtime: Duration(seconds: 600),
            remainingo2time: Duration(seconds: 1200),
            setmarker: ["mark-a"],
            setpo2: SetPO2(pascals: 130_000, setby: .computer),
            switchmix: SwitchMix(ref: "ean32"),
            tankpressure: [TankPressure(pascals: 21_000_000, ref: "tank1")],
            temperature: Temperature(kelvin: 291),
            tts: Duration(seconds: 90)
        )

        let dive = Dive(id: "dive1", samples: Samples(waypoint: [waypoint]))
        let profileData = ProfileData(repetitiongroup: [RepetitionGroup(dive: [dive])])
        var document = UDDFDocument(version: "3.2.3", generator: generator)
        document.profiledata = profileData

        let xmlData = try UDDFSerialization.write(document, prettyPrinted: true)
        let reparsed = try UDDFSerialization.parse(xmlData)
        let roundTripped = reparsed.profiledata?.repetitiongroup?.first?.dive?.first?.samples?.waypoint?.first

        XCTAssertEqual(roundTripped, waypoint)
    }

    /// A waypoint with all repeated-element arrays empty must not emit stray
    /// elements. This pins the clean output of the synthesized `encode(to:)`
    /// (the custom one was dropped in favour of synthesis plus the round-trip
    /// guardrail above).
    func testMinimalWaypointEmitsNoEmptyArrayElements() throws {
        let generator = Generator(name: "TestApp")
        let waypoint = Waypoint(depth: Depth(meters: 5), divetime: Duration(seconds: 30))
        let dive = Dive(id: "dive1", samples: Samples(waypoint: [waypoint]))
        let profileData = ProfileData(repetitiongroup: [RepetitionGroup(dive: [dive])])
        var document = UDDFDocument(version: "3.2.3", generator: generator)
        document.profiledata = profileData

        let xmlData = try UDDFSerialization.write(document, prettyPrinted: true)
        let xml = String(data: xmlData, encoding: .utf8) ?? ""

        XCTAssertFalse(xml.contains("<alarm"), "empty alarm array should emit nothing")
        XCTAssertFalse(xml.contains("<batterychargecondition"), "empty batterychargecondition array should emit nothing")
        XCTAssertFalse(xml.contains("<measuredpo2"), "empty measuredpo2 array should emit nothing")
        XCTAssertFalse(xml.contains("<setmarker"), "empty setmarker array should emit nothing")
        XCTAssertFalse(xml.contains("<tankpressure"), "empty tankpressure array should emit nothing")

        // Sanity: populated fields are still present.
        XCTAssertTrue(xml.contains("<depth>"))
        XCTAssertTrue(xml.contains("<divetime>"))
    }

    // MARK: - Legacy-location fallback for older uddf-swift placements

    func testParseLegacyPlacementOfProgramUnderInformationBeforeDive() throws {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <uddf version="3.2.3">
            <generator>
                <name>LegacyEmitter</name>
            </generator>
            <profiledata>
                <repetitiongroup>
                    <dive>
                        <informationbeforedive>
                            <program>scientific</program>
                        </informationbeforedive>
                    </dive>
                </repetitiongroup>
            </profiledata>
        </uddf>
        """

        let data = xml.data(using: .utf8)!
        let document = try UDDFSerialization.parse(data)

        let dive = document.profiledata?.repetitiongroup?.first?.dive?.first

        // Parser re-routes the legacy <program> location to its XSD home.
        XCTAssertEqual(dive?.informationafterdive?.program, .scientific)
    }

    // The HTML element page lists <equipmentused> under <informationafterdive>; the XSD
    // and Subsurface place it under <informationbeforedive>. The parser accepts either.
    func testParseHTMLStylePlacementOfEquipmentUsedUnderInformationAfterDive() throws {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <uddf version="3.2.3">
            <generator>
                <name>HTMLFollower</name>
            </generator>
            <profiledata>
                <repetitiongroup>
                    <dive>
                        <informationafterdive>
                            <greatestdepth>30.0</greatestdepth>
                            <equipmentused>
                                <leadquantity>4.5</leadquantity>
                            </equipmentused>
                        </informationafterdive>
                    </dive>
                </repetitiongroup>
            </profiledata>
        </uddf>
        """

        let data = xml.data(using: .utf8)!
        let document = try UDDFSerialization.parse(data)

        let dive = document.profiledata?.repetitiongroup?.first?.dive?.first

        // Parser re-routes the HTML-style placement to its XSD home.
        XCTAssertEqual(dive?.informationbeforedive?.equipmentused?.leadquantity, 4.5)
        XCTAssertEqual(dive?.informationafterdive?.greatestdepth?.meters, 30.0)
    }

    func testLegacyFallbackDoesNotOverwriteExplicitInformationAfterDiveValues() throws {
        // When a file has both the legacy *and* the new location, the new location wins.
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <uddf version="3.2.3">
            <generator>
                <name>MixedEmitter</name>
            </generator>
            <profiledata>
                <repetitiongroup>
                    <dive>
                        <informationbeforedive>
                            <program>scientific</program>
                        </informationbeforedive>
                        <informationafterdive>
                            <program>recreation</program>
                        </informationafterdive>
                    </dive>
                </repetitiongroup>
            </profiledata>
        </uddf>
        """

        let data = xml.data(using: .utf8)!
        let document = try UDDFSerialization.parse(data)

        let dive = document.profiledata?.repetitiongroup?.first?.dive?.first
        XCTAssertEqual(dive?.informationafterdive?.program, .recreation)
    }

    func testRoundTripKeepsNativeValuesUnchanged() throws {
        let dive = Dive(
            id: "dive1",
            informationbeforedive: InformationBeforeDive(
                airtemperature: Temperature(kelvin: 305.84999999999997),
                surfacepressure: Pressure(pascals: 55000.00000000001)
            ),
            informationafterdive: InformationAfterDive(
                greatestdepth: Depth(meters: 12.191999609856012)
            )
        )
        var original = UDDFDocument(generator: Generator(name: "TestApp"))
        original.profiledata = ProfileData(repetitiongroup: [RepetitionGroup(id: "group1", dive: [dive])])

        let parsed = try UDDFSerialization.parse(UDDFSerialization.write(original))
        let parsedDive = parsed.profiledata?.repetitiongroup?.first?.dive?.first

        XCTAssertEqual(parsedDive?.informationbeforedive?.airtemperature?.kelvin, 305.84999999999997)
        XCTAssertEqual(parsedDive?.informationbeforedive?.surfacepressure?.pascals, 55000.00000000001)
        XCTAssertEqual(parsedDive?.informationafterdive?.greatestdepth?.meters, 12.191999609856012)
    }
}
