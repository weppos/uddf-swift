# UDDF Swift Implementation Notes

## Parser vs Validator Philosophy

- **Parser**: Permissive - parse whatever valid XML exists, don't enforce UDDF rules
- **Validator**: Two modes
  - Default (strictMode: false): Allow real-world deviations with warnings
  - Strict (strictMode: true): Warnings become errors, full spec compliance

Use `addWarning()` for recommended fields (like generator.name), `addError()` for truly required data.

### Real-World First

The library prioritizes working with actual dive computer exports over strict spec compliance. When real-world files don't conform to spec recommendations (not requirements), the library should handle them gracefully with warnings, not errors.

## UDDF Extensions

Some dive computer exporters include fields that are not part of the UDDF specification. The library supports a limited set of these extensions when they are widely used in practice.

- **Salinity (`<salinity>`)**: Stored under `<informationbeforedive>` as `<salinity density="...">fresh|salt</salinity>`. This is an extension based on libdivecomputer's de-facto UDDF export behavior. Treat it as optional and preserve it on round-trip.

    ```xml
    <salinity density="1025.0">salt</salinity>
    ```

- **`<tts>` on `<waypoint>`**: Time-to-surface in seconds. Emitted by Shearwater Cloud Desktop. Preserved on round-trip but tagged in `Waypoint` under a `// MARK: - Non-spec extensions` block.

## Permissive parsing

The parser also tolerates a handful of non-spec inputs that show up in real-world files. They are routed to their XSD-correct location on parse and emitted at the XSD-correct location on write:

- `<equipmentused>` placed under `<informationafterdive>` (the location the HTML element page lists) is routed to `InformationBeforeDive` (where the XSD puts it).
- `<program>` placed under `<informationbeforedive>` (where older uddf-swift releases emitted it) is routed to `InformationAfterDive` (where the XSD puts it).
- `<divemode type="apnoe">` (the German spelling) decodes to `.apnea`; the writer always emits `"apnea"`.

## Attributed Intrinsic Scalars

Some UDDF elements combine an XML attribute with scalar text content, for example `<price currency="EUR">499.99</price>` or `<measuredpo2 ref="sensor-1">120000</measuredpo2>`. Inside `<waypoint>` this shape recurs for `<alarm level="…">`, `<batterychargecondition deviceref="…" tankref="…">`, `<setpo2 setby="…">`, and `<gradientfactor tissue="…">`. Each is modelled as a small struct carrying the attribute(s) plus the intrinsic value (`Alarm`, `BatteryChargeCondition`, `SetPO2`, `GradientFactor`), not flattened to a bare scalar; flattening silently drops the attribute on round-trip.

Where the XSD marks such an attribute `use="required"` (`batterychargecondition/@deviceref`, `setpo2/@setby`), the parser still treats it as optional so it can read real-world files that omit it. The library does not currently flag a missing required attribute as an error; that enforcement is left to the consumer (a future strict-mode validator check could add it).

When XML is pretty-printed, XMLCoder may expose the intrinsic text as whitespace-padded fragments during decode. The shared `decodeTrimmedIntrinsicValue(forKey:)` helper ignores that formatting whitespace for the scalar content of these elements: numeric values (e.g. `<measuredpo2>`) and short token text (e.g. the `<alarm>` category). Genuinely free-form prose (for example `<para>` inside `<notes>`) does not route through this helper and keeps the parser's global `trimValueWhitespaces = false` behavior.

## Unit Conversions

Each unit type stores one `Double` in the UDDF unit (Pa, K, m, m³, s). The native-unit initializers, decoding, and encoding never round, so parse and write stay lossless. A conversion rounds its result with the internal `Double.rounded(decimals:)` helper, which removes binary floating point noise such as `305.84999999999997`.

The decimals are not a precision policy: they sit far below any sensor, and a caller that wants sensor-level precision rounds the value itself. They follow three limits:

- A `Double` holds exact integers only up to 2^53, so `value * 10^decimals` must stay below that limit for realistic values. The helper returns a larger value unchanged.
- The rounding error of the stored value must not show in a getter. With 9 decimals, `Temperature(fahrenheit: 100.1).fahrenheit` gives `100.099999999`, so Fahrenheit uses 8.
- The rounding error of a getter must not show when the caller passes the value back to the initializer. With 8 decimals in the `feet` getter, `Depth(feet: Depth(meters: 0.4).feet).meters` gives `0.400000001`, so feet use 10. The error grows with the factor, so minutes use 11 and hours use 13.

For PSI, atmospheres, and cubic feet, no single number of decimals meets all the limits. Their getters return 6 decimals when that value converts back to the stored value exactly, and more decimals otherwise.

Cubic meters use 12 decimals because one cubic foot has exactly 12, so whole cubic feet stay exact.

## UDDF Specification Inconsistencies

The UDDF specification contains a few internal inconsistencies where the prose, the HTML element pages, the XSD, and the examples disagree. When sources conflict, this library treats the [XSD](https://www.streit.cc/resources/UDDF/v3.2.3/schema/uddf_3.2.3.xsd) as authoritative (it is the only machine-validatable definition), with Subsurface's emitter as the practical tie-breaker for real-world interop.

### `tankpressure`: `ref` vs `tankref`

The [`tankpressure` spec page](https://www.streit.cc/resources/UDDF/v3.2.3/en/tankpressure.html) defines the attribute as `ref`, but the XML example on the same page uses `tankref`:

```xml
<!-- From the spec example -->
<tankpressure tankref="tank_air">20000000.0</tankpressure>
<tankpressure tankref="tank_o2">18000000.0</tankpressure>
```

**Decision:** We use `ref` to stay consistent with `measuredpo2`, which also uses `ref` as a cross-reference attribute on an intrinsic scalar element. Real-world exporters should be tested to determine which attribute name they actually use; if `tankref` appears in practice, we may need to support both during parsing.

### `equipmentused`: HTML page vs XSD

The XSD (line 982) and Subsurface both place `<equipmentused>` inside `<informationbeforedive>`, and the XSD even carries a 2015 changelog entry noting that the older `<informationafterdive>` placement was a bug "now corrected". The HTML element page and the `informationafterdive` child-list page were never updated to match.

**Decision:** Follow the XSD — `equipmentused` lives on `InformationBeforeDive`, and we emit it there. The parser also accepts the HTML-style placement under `<informationafterdive>` and re-routes it.

### `program`: HTML pages aligned with XSD; older uddf-swift was wrong

XSD (line 1135), the element page, and the `informationafterdive` child-list page all agree: `<program>` is a child of `<informationafterdive>`. Older releases of this library placed it on `InformationBeforeDive` (following an outdated reading of the spec).

**Decision:** `program` lives on `InformationAfterDive`. The parser re-routes the legacy `<informationbeforedive>` placement so older uddf-swift output keeps loading.

### Orphaned elements

Two elements aren't defined in the XSD at all (`exercisebeforedive`, `hyperbaricfacilitytreatment`). Their HTML pages claim `<dive>` as the parent, but `<dive>`'s child list omits them — so they are unreachable from the schema graph.

| Element | Element-page parent claim | Our placement |
|---------|---------------------------|---------------|
| `exercisebeforedive` | `<dive>` | `informationbeforedive` |
| `hyperbaricfacilitytreatment` | `<dive>` | `informationafterdive` |

**Decision:** Treat these as documentation-only and keep them under the nearest information container so the data remains addressable. The chosen container matches what real-world exporters emit.

## Handling Enumerated Values in UDDF

The UDDF specification defines many attributes with fixed, enumerated values (e.g., `divemode type="closedcircuit"`). This document describes the three approaches for implementing these in Swift and when to use each.

**TL;DR**: Use **Option 2 (Hybrid Enum)** for robustness in real-world scenarios.

### Option 2: Hybrid Enum with Unknown Case (PREFERRED)

Use for attributes with fixed UDDF values that need resilience for real-world usage.

**When to use:**

- The UDDF spec defines fixed values (compulsory or recommended)
- Need to parse files from various sources without failure
- Future UDDF versions might add new values
- Need type safety for known values while handling unknowns gracefully

**Why this is preferred:**

- ✓ **Parsing never fails** - Unknown values don't crash the parser
- ✓ **Forward compatible** - New UDDF spec values handled automatically
- ✓ **Type safety** for known standard values
- ✓ **String conversion** always succeeds (database, user input, etc.)
- ✓ **Pattern matching** still exhaustive
- ✓ **Detect non-standard** values with `.isStandard` property

**Implementation:**

```swift
public struct DiveMode: Codable, Equatable {
    public enum ModeType: Equatable {
        case apnea
        case closedCircuit
        case openCircuit
        case semiClosedCircuit
        case unknown(String)  // Handles any non-standard value

        public var rawValue: String {
            switch self {
            case .apnea: return "apnea"
            case .closedCircuit: return "closedcircuit"
            case .openCircuit: return "opencircuit"
            case .semiClosedCircuit: return "semiclosedcircuit"
            case .unknown(let value): return value
            }
        }

        public init(rawValue: String) {
            switch rawValue {
            case "apnea", "apnoe": self = .apnea
            case "closedcircuit": self = .closedCircuit
            case "opencircuit": self = .openCircuit
            case "semiclosedcircuit": self = .semiClosedCircuit
            default: self = .unknown(rawValue)
            }
        }

        public var isStandard: Bool {
            if case .unknown = self {
                return false
            }
            return true
        }
    }

    public var type: ModeType?
}

extension DiveMode.ModeType: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let value = try container.decode(String.self)
        self.init(rawValue: value)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(self.rawValue)
    }
}
```

**Benefits:**

- ✓ Type safety for known values with exhaustive pattern matching
- ✓ Graceful degradation for unknown values
- ✓ Can detect and log non-standard values
- ✓ Database/string conversion via `init(rawValue:)` never fails

**Usage:**

```swift
// 1. Parsing files with unknown values - NO FAILURE!
// XML: <divemode type="gauge" />  (not in standard)
let doc = try UDDFSerialization.parse(data)  // ✓ Succeeds!

if let mode = waypoint.divemode?.type {
    if !mode.isStandard {
        print("⚠️  Non-standard mode: \(mode.rawValue)")
        // Log to analytics, warn user, etc.
    }
}

// 2. String conversion from database - ALWAYS SUCCEEDS!
let dbValue = "gauge"
let mode = DiveMode.ModeType(rawValue: dbValue)  // ✓ Creates .unknown("gauge")

// 3. Pattern matching with exhaustive checking
switch waypoint.divemode?.type {
case .closedCircuit:
    print("CCR dive")
case .openCircuit:
    print("OC dive")
case .apnea:
    print("Freediving")
case .semiClosedCircuit:
    print("SCR dive")
case .unknown(let value):
    print("Non-standard mode: \(value)")
case .none:
    print("No mode specified")
}

// 4. Creating values - Type-safe for standard, flexible for unknown
waypoint.divemode = DiveMode(type: .closedCircuit)  // ✓ Type-safe
waypoint.divemode = DiveMode(type: .unknown("gauge"))  // ✓ Also works
```

### Option 1: Simple Type-Safe Enum (FALLBACK)

Use only when you control all data sources and know they're strictly UDDF-compliant.

**When to use:**

- You control all UDDF file generation
- Data is guaranteed to only use standard values
- Want simpler code without `.unknown` case

**Warning:** ⚠️ Parsing will **fail completely** if file contains unknown values!

**Implementation:**

```swift
public enum ModeType: String, Codable {
    case apnea = "apnea"
    case closedCircuit = "closedcircuit"
    case openCircuit = "opencircuit"
    case semiClosedCircuit = "semiclosedcircuit"
}
```

**Problems:**

- ❌ Parsing fails on unknown values (throws `DecodingError`)
- ❌ String conversion returns `nil` for unknown values
- ❌ No forward compatibility with future UDDF specs

### Option 3: String Constants (SPECIAL CASES)

Use only for **recommended but not compulsory values** where users need arbitrary strings.

**When to use:**

- Values are recommended guidelines, not requirements
- Users legitimately need custom values
- The attribute accepts free-form text

**Implementation:**

```swift
public struct SomeElement: Codable, Equatable {
    public struct CommonValues {
        public static let recommended1 = "value1"
        public static let recommended2 = "value2"
    }

    public var attribute: String?  // Any string allowed
}
```

**Usage:**

```swift
element.attribute = SomeElement.CommonValues.recommended1
element.attribute = "my-custom-value"  // Also valid
```

### Decision Tree

```
Does the UDDF spec define fixed enumerated values?
├─ Yes → Use Option 2 (Hybrid Enum) ✓ PREFERRED
│        - Resilient to unknown values
│        - Type-safe for known values
│        - Forward compatible
│
└─ No → Are there recommended common values?
    ├─ Yes → Use Option 3 (String Constants)
    │
    └─ No → Use plain String
```

### Real-World Scenarios

#### Scenario 1: Parsing Unknown Values

**Problem:** File from Shearwater contains `<divemode type="gauge" />` (gauge mode is not in the UDDF spec)

**Option 1 Result:**

```swift
try UDDFSerialization.parse(data)  // ❌ Throws error, parsing fails
```

**Option 2 Result:**

```swift
let doc = try UDDFSerialization.parse(data)  // ✓ Succeeds
let mode = waypoint.divemode?.type  // .unknown("gauge")
print(mode?.isStandard)  // false
```

#### Scenario 2: Database String Conversion

**Problem:** Need to create enum from database string `"gauge"`

**Option 1 Result:**

```swift
if let mode = ModeType(rawValue: "gauge") {
    // Never executes - returns nil
} else {
    // ❌ Conversion failed, need error handling
}
```

**Option 2 Result:**

```swift
let mode = ModeType(rawValue: "gauge")  // ✓ Always succeeds
// Returns .unknown("gauge")
```

#### Scenario 3: Logging Non-Standard Values

**Option 2 Only:**

```swift
func validateDive(_ dive: Dive) {
    for waypoint in dive.samples?.waypoint ?? [] {
        if let mode = waypoint.divemode?.type, !mode.isStandard {
            logger.warning("Non-standard dive mode: \(mode.rawValue)")
        }

        if let kind = waypoint.decostop?.kind, !kind.isStandard {
            logger.warning("Non-standard deco stop: \(kind.rawValue)")
        }
    }
}
```

### Examples in This Library

#### Implemented with Option 2

- **`DiveMode.ModeType`** - Dive breathing apparatus modes in [UDDF divemode element](https://www.streit.cc/resources/UDDF/v3.2.3/en/divemode.html)
  - Standard: `.apnea`, `.closedCircuit`, `.openCircuit`, `.semiClosedCircuit`
  - Unknown: `.unknown(String)`
  - The decoder also accepts the German spelling `"apnoe"` and maps it to `.apnea`; the encoder always emits `"apnea"`.

- **`DecoStop.StopKind`** - Decompression stop types in [UDDF waypoint element](https://www.streit.cc/resources/UDDF/v3.2.3/en/waypoint.html)
  - Standard: `.mandatory`, `.safety`
  - Unknown: `.unknown(String)`

#### Not Currently Used

- **Option 1**: Reserved for strictly controlled environments only
- **Option 3**: Would be appropriate for free-form fields (not yet needed)

### Adding New Enumerated Types

When adding support for a new UDDF element with enumerated values:

1. Check the [UDDF specification](https://www.streit.cc/resources/UDDF/v3.2.3/en/) for the attribute definition
2. **Default to Option 2** (hybrid enum) unless you have a specific reason not to
3. Implement as a nested type within the parent struct
4. Include `.unknown(String)` case and `.isStandard` property
5. Add `init(rawValue:)` and manual `Codable` conformance
6. Document with links to the relevant UDDF spec section
7. Add test cases for:
   - All standard enum values
   - Unknown/non-standard values
   - String-to-enum conversion
   - Parsing resilience
